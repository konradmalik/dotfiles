# shellcheck shell=bash
# baker: restic for a single repository, plus what the scheduled jobs need on
# top of it. Everything about the repository comes from the environment, set by
# the baker-<name> wrapper that default.nix generates for each repository:
#
#   RESTIC_REPOSITORY, RESTIC_PASSWORD_FILE   plus whatever the backend needs
#   BAKER_NAME                                repository name, for healthchecks
#   BAKER_INCLUDE_FILE, BAKER_EXCLUDE_FILE    one path or pattern per line
#   BAKER_KEEP                                forget flags, "--keep-daily 7 ..."
#   BAKER_MOUNT_POINT                         where the repository's disk mounts, if any
#   BAKER_PING_URL, BAKER_PING_KEY_FILE       healthchecks endpoint and project ping key
set -uo pipefail

usage() {
    echo "usage: baker-$BAKER_NAME <command> [args]"
    echo
    echo "commands:"
    echo "  backup          back up the configured paths"
    echo "  forget [args]   apply the retention policy, pass --prune to also free the space"
    echo "  check [args]    verify the repository"
    echo "  run <command>   (used in systemd/launchd units) run one of the above as a scheduled job: log it, report backups to healthchecks"
    echo
    echo "anything else is passed to restic as is, e.g. snapshots, init or unlock."
}

# --retry-lock makes every command wait for a lock held by another host sharing
# the repository instead of failing immediately. forget --prune takes an
# exclusive lock and would otherwise fail whenever any other host is backing up.
#
# With the disk away its mount point is a plain directory on the root
# filesystem, and a repository initialized in there would silently take every
# backup.
restic() {
    if [[ -n ${BAKER_MOUNT_POINT-} ]] && ! mountpoint -q "$BAKER_MOUNT_POINT"; then
        echo "nothing is mounted at $BAKER_MOUNT_POINT" >&2
        return 10
    fi
    command restic --retry-lock 1h "$@"
}

# An interrupted run (a laptop going to sleep mid-backup) leaves its lock in the
# repository. restic only removes locks that are provably stale: from this host
# with a dead pid, or not refreshed for 30 minutes. So this can never race a
# live run on any host.
unlock_stale() {
    echo "--> removing stale locks"
    restic unlock
}

backup() {
    echo "--> backing up"
    unlock_stale
    restic backup \
        --files-from "$BAKER_INCLUDE_FILE" \
        --exclude-file "$BAKER_EXCLUDE_FILE" \
        --exclude-caches \
        --exclude-if-present .nobackup
}

# host,paths is restic's default, spelled out because it matters: with one
# repository shared by several machines, grouping by paths alone would pool
# every host into one group, so one machine's snapshots could satisfy the policy
# and another's be forgotten whole.
forget() {
    local keep
    read -ra keep <<<"$BAKER_KEEP"
    echo "--> applying the retention policy"
    unlock_stale
    restic forget --group-by host,paths "${keep[@]}" "$@"
}

check() {
    echo "--> checking the repository"
    unlock_stale
    restic check "$@"
}

# Changes whenever the machine sleeps: the time of the last wake on darwin, the
# number of suspends so far on linux. Nothing holds off a closed lid, and
# restic suspended for longer than its 30 minute lock timeout aborts on wake
# rather than carry on with a lock someone may have removed meanwhile.
sleep_mark() {
    /usr/sbin/sysctl -n kern.waketime 2>/dev/null || cat /sys/power/suspend_stats/success 2>/dev/null
}

report() {
    # restic ends with its own summary, so the body is simply the tail of the
    # log, minus progress and blank line noise
    grep -vE '^(\[|$)' | tail -n 15 |
        curl --fail --silent --show-error --max-time 10 --retry 5 --output /dev/null --data-binary @- \
            "$BAKER_PING_URL/$(<"$BAKER_PING_KEY_FILE")/$(uname -n)-$BAKER_NAME-backup/$1?create=1"
}

run() {
    local job="${1:?usage: run <command>}"

    # A local repository sits on a disk that is not always attached, and there
    # is nothing to report while it is away.
    if [[ $RESTIC_REPOSITORY == /* && ! -e $RESTIC_REPOSITORY/config ]]; then
        echo "$RESTIC_REPOSITORY is not available, skipping"
        return 0
    fi

    local log mark code
    log="$(mktemp)"
    # shellcheck disable=SC2064 # expand now, the variable is local
    trap "rm -f '$log'" EXIT

    echo "=== $* started $(date)"
    mark="$(sleep_mark)"
    if main "$@" 2>&1 | tee "$log"; then code=0; else code="${PIPESTATUS[0]}"; fi
    echo "=== $* finished with exit code $code $(date)"

    # A run cut short by sleep is not worth an alert: the next one cleans up the
    # stale lock and reuses the data already uploaded. It is only logged, so the
    # check still goes down if no run succeeds in time.
    if [[ $job == backup ]]; then
        if ((code != 0)) && [[ $(sleep_mark) != "$mark" ]]; then
            echo "=== the machine slept during the run, not reporting a failure"
            report log <"$log"
        else
            report "$code" <"$log"
        fi
    fi

    return "$code"
}

main() {
    local cmd="${1-}"
    shift || true
    case "$cmd" in
    backup | forget | check | run) "$cmd" "$@" ;;
    "" | help | -h | --help) usage ;;
    *) restic "$cmd" "$@" ;;
    esac
}

main "$@"

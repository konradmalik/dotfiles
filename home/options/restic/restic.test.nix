# the restic option through home-manager, with a local repository. Old
# snapshots are seeded with plain restic, since baker's backup takes no --time.
{ pkgs, inputs }:
pkgs.testers.runNixOSTest {
  name = "restic";

  nodes.machine =
    { pkgs, ... }:
    {
      imports = [ inputs.home-manager.nixosModules.home-manager ];

      users.users.konrad = {
        isNormalUser = true;
        uid = 1000;
      };

      environment = {
        systemPackages = [ pkgs.restic ];
        etc = {
          "restic-password".text = "test";
          "ping-key".text = "key";
        };
      };

      # a fake healthchecks, it only logs the paths it was pinged at
      systemd.services.fake-hc = {
        wantedBy = [ "multi-user.target" ];
        serviceConfig.ExecStart = "${pkgs.python3}/bin/python3 -u ${pkgs.writeText "fake-hc.py" ''
          from http.server import BaseHTTPRequestHandler, HTTPServer

          class Handler(BaseHTTPRequestHandler):
              def do_POST(self):
                  self.rfile.read(int(self.headers["Content-Length"]))
                  self.send_response(200)
                  self.end_headers()

          HTTPServer(("127.0.0.1", 8000), Handler).serve_forever()
        ''}";
      };

      systemd.tmpfiles.rules = [
        "d /var/backup 0755 konrad users -"
        # a writable directory nothing is mounted at
        "d /var/unmounted 0755 konrad users -"
      ];

      home-manager = {
        useGlobalPkgs = true;
        useUserPackages = true;
        users.konrad = {
          imports = [ ./. ];

          home.stateVersion = "26.11";

          konrad.programs.restic = {
            enable = true;
            passwordFile = "/etc/restic-password";
            healthchecks = {
              url = "http://127.0.0.1:8000";
              pingKeyFile = "/etc/ping-key";
            };
            repositories.local = {
              repository = "/var/backup/restic";
              includes = [ "/home/konrad/data" ];
            };
            repositories.unmounted = {
              repository = "/var/unmounted/restic";
              mountPoint = "/var/unmounted";
              includes = [ "/home/konrad/data" ];
            };
          };
        };
      };
    };

  testScript =
    # python
    ''
      import json
      import shlex

      def konrad(cmd):
          return machine.succeed(f"su - konrad -c {shlex.quote(cmd)}")

      def exit_code(cmd):
          return int(konrad(f"{cmd} >/dev/null 2>&1; echo $?").strip())

      def pinged(path):
          machine.wait_until_succeeds(f"journalctl -u fake-hc.service | grep -F 'POST /key/{path}?create=1'", timeout=30)

      restic = "RESTIC_REPOSITORY=/var/backup/restic RESTIC_PASSWORD_FILE=/etc/restic-password restic"

      machine.wait_for_unit("home-manager-konrad.service")
      machine.wait_for_open_port(8000)

      konrad(
          "mkdir -p data/sub data/node_modules/pkg data/skip"
          " && echo keep > data/keep.txt"
          " && echo nested > data/sub/file"
          " && echo dep > data/node_modules/pkg/index.js"
          " && echo secret > data/skip/file && touch data/skip/.nobackup"
      )

      with subtest("scheduled jobs skip a local repository that is not there"):
          assert "is not available, skipping" in konrad("baker-local run backup")

      with subtest("a repository whose mount point has nothing mounted is refused"):
          assert exit_code("baker-unmounted init") == 10
          konrad("test ! -e /var/unmounted/restic")

      with subtest("a failed backup reports its exit code"):
          konrad("baker-local init")
          konrad("mv data data.away")
          code = exit_code("baker-local run backup")
          assert code != 0
          pinged(f"machine-local-backup/{code}")
          konrad("mv data.away data")

      with subtest("maintenance does not report"):
          konrad("baker-local run check")
          machine.fail("journalctl -u fake-hc.service | grep -F 'local-check'")

      with subtest("backup and restore round trip, minus the excludes"):
          konrad("baker-local run backup")
          pinged("machine-local-backup/0")
          konrad("baker-local restore latest --host machine --target /tmp/restore")
          konrad("diff /tmp/restore/home/konrad/data/keep.txt data/keep.txt")
          konrad("diff /tmp/restore/home/konrad/data/sub/file data/sub/file")
          konrad("test ! -e /tmp/restore/home/konrad/data/node_modules")
          # restic keeps a .nobackup directory and its marker, only the rest goes
          konrad("test ! -e /tmp/restore/home/konrad/data/skip/file")

      with subtest("forget applies the default retention per host"):
          konrad(f"for d in $(seq -w 1 20); do {restic} backup -q /home/konrad/data --time \"2020-01-$d 12:00:00\"; done")
          konrad(f"{restic} backup -q /home/konrad/data --host other")
          konrad("baker-local forget")
          snapshots = json.loads(konrad(f"{restic} snapshots --json"))
          kept = sorted(s["time"][:10] for s in snapshots if s["hostname"] == "machine")
          # hourly 12 keeps the 12 newest, which cover every other rule. On top of
          # that restic keeps the oldest snapshot when a rule has fewer periods of
          # history than it asks for: here monthly 12 only spans 2 months.
          old = ["2020-01-01"] + [f"2020-01-{d:02}" for d in range(10, 21)]
          assert kept[:-1] == old and not kept[-1].startswith("2020"), kept
          assert sum(s["hostname"] == "other" for s in snapshots) == 1

      with subtest("every job has its timer"):
          for job in ["backup", "check", "forget"]:
              konrad(f"test -L .config/systemd/user/timers.target.wants/baker-local-{job}.timer")
    '';
}

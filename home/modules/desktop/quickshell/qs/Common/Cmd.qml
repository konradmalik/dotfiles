pragma Singleton
import Quickshell
import qs.Config

Singleton {
    id: root

    function run(argv) {
        Quickshell.execDetached(argv);
    }

    // For anything that should outlive the shell. A detached process still sits
    // in quickshell.service's cgroup, and restarting the service kills the lot,
    // so these get a scope of their own.
    function spawn(argv, workingDirectory) {
        Quickshell.execDetached({
            command: [Env.systemdRun, "--user", "--scope", "--collect", "--quiet", "--"].concat(argv),
            workingDirectory: workingDirectory ?? ""
        });
    }

    function term(command) {
        root.spawn(Env.terminalArgv.concat([command]));
    }

    // Not entry.execute(): that one ignores Terminal=true.
    function launch(entry) {
        const argv = entry.runInTerminal ? Env.terminalArgv.concat(['exec "$@"', "sh"], entry.command) : entry.command;
        root.spawn(argv, entry.workingDirectory);
    }

    // Every json this shell reads comes off a process that is allowed to fail,
    // print a warning first, or be halfway through writing, so no caller wants
    // a parse error thrown at it -- they want the fallback and their old value.
    function json(text, fallback) {
        try {
            return JSON.parse(text);
        } catch (e) {
            return fallback;
        }
    }
}

import QtQml
import org.kde.taskmanager as TaskManager
import "../package/contents/ui/code/TaskTools.js" as TaskTools

QtObject {
    id: root
    property int passed: 0
    property int failed: 0
    property var failures: []

    function check(cond, msg) {
        if (cond) {
            passed++;
        } else {
            failed++;
            failures.push(msg);
        }
    }

    function makeTask(idx, opts) {
        opts = opts || {};
        return {
            index: idx,
            model: {
                IsLauncher: !!opts.launcher,
                IsStartup: !!opts.startup,
                IsGroupParent: !!opts.groupParent,
                IsHidden: !!opts.hidden
            },
            modelIndex: function() { return idx; }
        };
    }

    function makeHarness(opts) {
        opts = opts || {};
        const tasks = {
            activated: [],
            taskList: { children: [] },
            tasksModel: {
                activeTask: opts.activeTask,
                requestActivate: function(idx) { tasks.activated.push(idx); },
                data: function(idx, role) {
                    if (opts.dataFn) return opts.dataFn(idx, role);
                    return undefined;
                },
                rowCount: function(idx) {
                    if (opts.rowCountFn) return opts.rowCountFn(idx);
                    return 0;
                },
                makeModelIndex: function(a, b) {
                    if (opts.makeModelIndexFn) return opts.makeModelIndexFn(a, b);
                    return undefined;
                }
            }
        };
        tasks.taskList.children = opts.children || [];
        return tasks;
    }

    function runCase(name, children, activeTask, next, wheelEnabled, skipMinimized, wrap, anchor, expected, opts) {
        opts = opts || {};
        const tasks = makeHarness({
            activeTask: activeTask,
            children: children,
            dataFn: opts.dataFn,
            rowCountFn: opts.rowCountFn,
            makeModelIndexFn: opts.makeModelIndexFn
        });
        const args = [anchor === undefined ? null : anchor, next, skipMinimized, wheelEnabled, tasks];
        if (!opts.useDefaultWrap) {
            args.push(wrap);
        }
        TaskTools.activateNextPrevTask.apply(null, args);
        const actual = JSON.stringify(tasks.activated);
        root.check(actual === JSON.stringify(expected), name + ": expected " + JSON.stringify(expected) + ", got " + actual);
    }

    function spacer() {
        return makeTask(999);
    }

    function run() {
        // AllTask mode: launchers excluded, three windows 10, 11, 12.
        const c = [makeTask(10), makeTask(11), makeTask(12), spacer()];

        // Wrap enabled (default behavior).
        runCase("all: middle next wrap on", c, 11, true, 1, false, true, undefined, [12]);
        runCase("all: middle prev wrap on", c, 11, false, 1, false, true, undefined, [10]);
        runCase("all: last next wraps to first", c, 12, true, 1, false, true, undefined, [10]);
        runCase("all: first prev wraps to last", c, 10, false, 1, false, true, undefined, [12]);

        // Wrap disabled (new checkbox unchecked).
        runCase("all: middle next wrap off", c, 11, true, 1, false, false, undefined, [12]);
        runCase("all: middle prev wrap off", c, 11, false, 1, false, false, undefined, [10]);
        runCase("all: last next wrap off is no-op", c, 12, true, 1, false, false, undefined, []);
        runCase("all: first prev wrap off is no-op", c, 10, false, 1, false, false, undefined, []);

        // Old 5-argument call (no wrap argument) keeps wrapping.
        runCase("all: 5-arg call defaults to wrap", c, 12, true, 1, false, true, undefined, [10], {useDefaultWrap: true});

        // Launchers are skipped; active not in cycle list starts at first task.
        const withLauncher = [makeTask(5, {launcher: true}), makeTask(10), makeTask(11), spacer()];
        runCase("all: launcher excluded, active launcher starts at first", withLauncher, 5, true, 1, false, false, undefined, [10]);
        runCase("all: launcher excluded, active task last next no-op", withLauncher, 11, true, 1, false, false, undefined, []);

        // Skip minimized tasks.
        const minimized = [makeTask(10), makeTask(11, {hidden: true}), makeTask(12), spacer()];
        runCase("all: skip minimized on", minimized, 10, true, 1, true, true, undefined, [12]);
        runCase("all: skip minimized off", minimized, 10, true, 1, false, true, undefined, [11]);

        // Single task: no wrap -> no-op; wrap -> activates same task (upstream behavior).
        const single = [makeTask(10), spacer()];
        runCase("all: single task wrap off no-op", single, 10, true, 1, false, false, undefined, []);
        runCase("all: single task wrap on re-activates", single, 10, true, 1, false, true, undefined, [10]);

        // TaskOnly mode (wheelEnabled = 2), single window anchor.
        const anchorSingle = makeTask(20);
        runCase("taskonly: single anchor activates it", [anchorSingle, spacer()], 10, true, 2, false, false, anchorSingle, [20], {
            dataFn: function(idx, role) {
                if (role === TaskManager.AbstractTasksModel.WinIdList) return [1001];
                if (role === TaskManager.AbstractTasksModel.IsHidden) return false;
                return undefined;
            }
        });
        runCase("taskonly: single hidden anchor skipped", [anchorSingle, spacer()], 10, true, 2, true, false, anchorSingle, [], {
            dataFn: function(idx, role) {
                if (role === TaskManager.AbstractTasksModel.WinIdList) return [1001];
                if (role === TaskManager.AbstractTasksModel.IsHidden) return true;
                return undefined;
            }
        });

        // TaskOnly mode, group parent anchor with two windows (child indices 200, 201).
        const groupAnchor = makeTask(20, {groupParent: true});
        const groupChildren = [makeTask(10), groupAnchor, spacer()];
        const groupOpts = {
            dataFn: function(idx, role) {
                if (role === TaskManager.AbstractTasksModel.WinIdList) return [1001, 1002];
                if (role === TaskManager.AbstractTasksModel.IsHidden) return false;
                return undefined;
            },
            rowCountFn: function(idx) { return idx === 20 ? 2 : 0; },
            makeModelIndexFn: function(a, b) { return 200 + b; }
        };
        runCase("taskonly group: first window next wrap on", groupChildren, 200, true, 2, false, true, groupAnchor, [201], groupOpts);
        runCase("taskonly group: last window next wrap on", groupChildren, 201, true, 2, false, true, groupAnchor, [200], groupOpts);
        runCase("taskonly group: first window prev wrap on", groupChildren, 200, false, 2, false, true, groupAnchor, [201], groupOpts);
        runCase("taskonly group: first window prev wrap off no-op", groupChildren, 200, false, 2, false, false, groupAnchor, [], groupOpts);
        runCase("taskonly group: last window next wrap off no-op", groupChildren, 201, true, 2, false, false, groupAnchor, [], groupOpts);
        runCase("taskonly group: first window next wrap off", groupChildren, 200, true, 2, false, false, groupAnchor, [201], groupOpts);
        runCase("taskonly group: last window prev wrap off", groupChildren, 201, false, 2, false, false, groupAnchor, [200], groupOpts);

        root.check(failed === 0, failed + " failed: " + failures.join(" | "));
        console.log("TaskTools wheel tests: " + passed + " passed, " + failed + " failed");
        return failed === 0 ? "PASS" : "FAIL";
    }
}

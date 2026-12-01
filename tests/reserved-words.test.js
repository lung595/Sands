// No QML name that is a JavaScript reserved word — run with: gjs tests/reserved-words.test.js (from the plugin root)
// Some Qt versions refuse `property bool short` (issue #43), others take it, so
// the local shell cannot be trusted to catch it: the whole widget then fails
// to load for the user.
imports.searchPath.unshift(imports.gi.GLib.path_get_dirname(imports.system.programPath));
const { read, eq, done, listFiles } = imports.harness;

// ES3's future reserved words included: older parsers still refuse them
const RESERVED = new Set(("abstract boolean break byte case catch char class const continue debugger default delete do double " +
    "else enum export extends false final finally float for function goto if implements import in instanceof int interface " +
    "let long native new null package private protected public return short static super switch synchronized this throw " +
    "throws transient true try typeof var void volatile while with yield").split(" "));

function badNames(text) {
    return [...text.matchAll(/\bproperty\s+[\w.]+(?:<[^>]*>)?\s+(\w+)|\bsignal\s+(\w+)|\bfunction\s+(\w+)/g)]
        .map(m => m[1] || m[2] || m[3])
        .filter(n => RESERVED.has(n));
}

// The rule itself
eq(badNames("property bool short: false"), ["short"], "a reserved property name fails");
eq(badNames("property bool compact: false"), [], "a plain one passes");
eq(badNames("property list<Item> long"), ["long"], "a typed list is read too");

const files = listFiles("", p => p.endsWith(".qml"), (p, n) => n.startsWith(".") || n === "out");
for (const f of files)
    eq(badNames(read(f)), [], f + " declares no reserved name");
done();

# Session-bus listen

Session bus `org.roojs.IBus.SherpaOnnx`, path `/org/roojs/IBus/SherpaOnnx`.

`Start()` opens the mic. `Stop()` ends it. Click a text field with Sherpa selected first, so `Start` has a language pack. IBus does not take this text.

`Text(s text, u position, b partial)` — `position` is a character offset. Keep the characters before it and append `text`.

## Vala

```vala
[DBus (name = "org.roojs.IBus.SherpaOnnx")]
private interface ListenClient : GLib.Object {
    public abstract void start() throws GLib.Error;
    public abstract void stop() throws GLib.Error;
    public signal void text(string text, uint position, bool partial);
}

ListenClient proxy = GLib.Bus.get_proxy_sync(
    GLib.BusType.SESSION,
    "org.roojs.IBus.SherpaOnnx",
    "/org/roojs/IBus/SherpaOnnx");

var transcript = "";
proxy.text.connect((said, at, live) => {
    var cut = transcript.index_of_nth_char((long) at);
    transcript = transcript.substring(0, cut) + said;
    print("%s\n", transcript);
});

proxy.start();
```

## GJS

```javascript
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';

const bus = Gio.bus_get_sync(Gio.BusType.SESSION, null);
const proxy = Gio.DBusProxy.new_sync(
    bus, Gio.DBusProxyFlags.NONE, null,
    'org.roojs.IBus.SherpaOnnx',
    '/org/roojs/IBus/SherpaOnnx',
    'org.roojs.IBus.SherpaOnnx',
    null);

let transcript = '';

proxy.connect('g-signal', (_proxy, _sender, signal, params) => {
    if (signal !== 'Text')
        return;
    const [said, at] = params.deepUnpack();
    transcript = [...transcript].slice(0, at).join('') + said;
    print(transcript);
});

proxy.call_sync('Start', null, Gio.DBusCallFlags.NONE, -1, null);

const loop = new GLib.MainLoop(null, false);
GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, 8, () => {
    proxy.call_sync('Stop', null, Gio.DBusCallFlags.NONE, -1, null);
    loop.quit();
    return GLib.SOURCE_REMOVE;
});
loop.run();
```

## Full example

[`src/dbus/main.vala`](../src/dbus/main.vala) is the GTK window. The package installs it at `/usr/share/ibus-sherpa-onnx/examples/ibus-sherpa-onnx-dbus`.

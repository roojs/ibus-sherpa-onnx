/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public License
 * along with this library; if not, write to the Free Software Foundation,
 * Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301  USA
 */

/**
 * Example client for the engine's session-bus listen.
 *
 * Installed at
 * /usr/share/ibus-sherpa-onnx/examples/ibus-sherpa-onnx-dbus
 *
 * Start talking calls Start on org.roojs.IBus.SherpaOnnx.
 * Text lands in the text view. Focus does not matter.
 * The engine keeps the microphone.
 */
[DBus (name = "org.roojs.IBus.SherpaOnnx")]
private interface ListenClient : GLib.Object
{
	public abstract void start() throws GLib.Error;
	public abstract void stop() throws GLib.Error;
	public signal void text(string text, uint position, bool partial);
}

private class Demo : Gtk.ApplicationWindow
{
	private Gtk.TextView view;
	private Gtk.Button button;
	private ListenClient proxy;
	private bool have_proxy = false;
	private bool named = false;
	private bool listening = false;
	private int phase = 0;
	private int dot_len = 0;
	private uint timer = 0;

	/**
	 * Text view, Start talking button, and the session-bus proxy.
	 *
	 * @param app process that owns this window
	 */
	public Demo(Gtk.Application app)
	{
		GLib.Object(application: app, title: "ibus-sherpa-onnx-dbus",
			default_width: 520, default_height: 240);
		this.view = new Gtk.TextView() {
			wrap_mode = Gtk.WrapMode.WORD,
			hexpand = true,
			vexpand = true,
			left_margin = 8,
			right_margin = 8,
			top_margin = 8,
			bottom_margin = 8
		};
		var scrolled = new Gtk.ScrolledWindow() {
			hexpand = true,
			vexpand = true,
			child = this.view
		};
		this.button = new Gtk.Button.with_label("Engine is not running") {
			sensitive = false,
			halign = Gtk.Align.END,
			margin_end = 8,
			margin_bottom = 8
		};
		var box = new Gtk.Box(Gtk.Orientation.VERTICAL, 8);
		box.append(scrolled);
		box.append(this.button);
		this.child = box;

		try {
			this.proxy = GLib.Bus.get_proxy_sync(GLib.BusType.SESSION,
				"org.roojs.IBus.SherpaOnnx", "/org/roojs/IBus/SherpaOnnx");
			this.have_proxy = true;
		} catch (GLib.Error err) {
			GLib.warning("%s", err.message);
		}

		this.button.clicked.connect(() => {
			if (!this.named || !this.have_proxy) {
				return;
			}
			if (this.listening) {
				try {
					this.proxy.stop();
				} catch (GLib.Error err) {
					GLib.warning("%s", err.message);
					return;
				}
				this.listening = false;
				this.button.label = "Start talking";
				if (this.dot_len > 0) {
					Gtk.TextIter end, from;
					this.view.buffer.get_end_iter(out end);
					this.view.buffer.get_end_iter(out from);
					from.backward_chars(this.dot_len);
					this.view.buffer.delete(ref from, ref end);
					this.dot_len = 0;
				}
				return;
			}
			try {
				this.proxy.start();
			} catch (GLib.Error err) {
				GLib.warning("%s", err.message);
				return;
			}
			this.view.buffer.text = "";
			this.dot_len = 0;
			this.listening = true;
			this.button.label = "Stop";
			this.phase = 0;
			Gtk.TextIter tail;
			this.view.buffer.get_end_iter(out tail);
			this.view.buffer.insert(ref tail, ".", -1);
			this.dot_len = 1;
		});

		if (this.have_proxy) {
			this.proxy.text.connect((said, at, live) => {
				Gtk.TextIter iter, end;
				this.view.buffer.get_start_iter(out iter);
				iter.forward_chars((int) at);
				this.view.buffer.get_end_iter(out end);
				this.view.buffer.delete(ref iter, ref end);
				this.view.buffer.get_start_iter(out iter);
				iter.forward_chars((int) at);
				this.view.buffer.insert(ref iter, said, -1);
				this.dot_len = 0;
				if (live || !this.listening) {
					return;
				}
				this.phase = 0;
				Gtk.TextIter tail;
				this.view.buffer.get_end_iter(out tail);
				this.view.buffer.insert(ref tail, ".", -1);
				this.dot_len = 1;
			});
		}

		GLib.Bus.watch_name(GLib.BusType.SESSION, "org.roojs.IBus.SherpaOnnx",
			GLib.BusNameWatcherFlags.NONE,
			(connection, name, owner) => {
				this.named = true;
				if (this.listening) {
					return;
				}
				this.button.label = "Start talking";
				this.button.sensitive = this.have_proxy;
			},
			(connection, name) => {
				this.named = false;
				this.listening = false;
				this.button.label = "Engine is not running";
				this.button.sensitive = false;
				if (this.dot_len > 0) {
					Gtk.TextIter end, from;
					this.view.buffer.get_end_iter(out end);
					this.view.buffer.get_end_iter(out from);
					from.backward_chars(this.dot_len);
					this.view.buffer.delete(ref from, ref end);
					this.dot_len = 0;
				}
			});

		this.close_request.connect(() => {
			if (!this.listening || !this.have_proxy) {
				return false;
			}
			try {
				this.proxy.stop();
			} catch (GLib.Error err) {
				GLib.warning("%s", err.message);
			}
			this.listening = false;
			return false;
		});

		this.timer = GLib.Timeout.add(300, () => {
			if (this.dot_len == 0) {
				return GLib.Source.CONTINUE;
			}
			this.phase = (this.phase + 1) % 4;
			var dots = ".";
			switch (this.phase) {
			case 0:
				dots = ".";
				break;

			case 1:
			case 3:
				dots = "..";
				break;

			default:
				dots = "...";
				break;
			}
			Gtk.TextIter end, from, at;
			this.view.buffer.get_end_iter(out end);
			this.view.buffer.get_end_iter(out from);
			from.backward_chars(this.dot_len);
			this.view.buffer.delete(ref from, ref end);
			this.view.buffer.get_end_iter(out at);
			this.view.buffer.insert(ref at, dots, -1);
			this.dot_len = dots.char_count();
			return GLib.Source.CONTINUE;
		});
	}
}

int main(string[] args)
{
	var app = new Gtk.Application("org.roojs.ibus-sherpa-onnx-dbus",
		GLib.ApplicationFlags.DEFAULT_FLAGS);
	app.activate.connect(() => {
		var demo = new Demo(app);
		demo.present();
	});
	return app.run(args);
}

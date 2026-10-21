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

namespace IBSO
{
	/**
	 * Session-bus listen. The engine keeps the mic. A host app
	 * calls {@link start} and reads {@link text}. IBus does not
	 * take that transcript and cannot stop the listen.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var listener = new Listener();
	 * connection.register_object("/org/roojs/IBus/SherpaOnnx", listener);
	 * listener.start();
	 * }}}
	 *
	 * Name ''org.roojs.IBus.SherpaOnnx'', path
	 * ''/org/roojs/IBus/SherpaOnnx''. {@link text} is D-Bus
	 * ''Text'' (text, position, partial).
	 */
	[DBus (name = "org.roojs.IBus.SherpaOnnx")]
	public class Listener : GLib.Object
	{
		/** True while this listen owns the mic. */
		internal bool active = false;

		/**
		 * Character offset in the running transcript where the
		 * current partial starts. Advances when a range finishes.
		 */
		internal uint position = 0;

		/** Context whose pack {@link start} opened. */
		private Engine owner;

		/** True after {@link stop} until the encoder tail has flushed. */
		private bool stopping = false;

		/**
		 * Advance {@link position} when a range finishes.
		 */
		public Listener()
		{
			this.text.connect((said, at, live) => {
				if (live) {
					return;
				}
				this.position = at + (uint) said.char_count();
			});
		}

		/**
		 * Transcript update.
		 *
		 * ''position'' is the character offset where ''text'' starts.
		 * ''partial'' true replaces from that offset through the end.
		 * The hypothesis can still change. ''partial'' false finishes
		 * the range. The next signal's position is this position plus
		 * the committed length.
		 *
		 * @param text hypothesis, or the finished utterance
		 * @param position character offset where text starts
		 * @param partial true while the hypothesis can still change
		 */
		public signal void text(string text, uint position, bool partial);

		/**
		 * Open the shared mic for the engine that last focused.
		 * Takes the mic if a hotkey listen is already on.
		 *
		 * @throws GLib.DBusError no context has focused, or no model
		 */
		public void start() throws GLib.Error
		{
			if (this.active) {
				return;
			}
			if (Engine.last_focus == null) {
				throw new GLib.DBusError.FAILED("No input has focused the engine");
			}
			this.owner = Engine.last_focus;
			this.position = 0;
			this.stopping = false;
			this.active = true;
			GLib.debug("dbus listen on");
			this.owner.update_listening(true, true);
			if (Engine.shared == null || !Engine.shared.listening) {
				this.active = false;
				throw new GLib.DBusError.FAILED("Speech model is not loaded");
			}
		}

		/**
		 * Drain the encoder tail, stream that endpoint, then release
		 * the mic. Ignored when this listen is already stopping.
		 */
		public void stop() throws GLib.Error
		{
			if (!this.active || this.stopping) {
				return;
			}
			if (Engine.shared == null || !Engine.shared.listening) {
				this.active = false;
				return;
			}
			this.stopping = true;
			var mic = Engine.shared;
			var hid = (ulong) 0;
			hid = mic.flushed.connect(() => {
				mic.disconnect(hid);
				this.stopping = false;
				this.active = false;
				GLib.debug("dbus listen off");
			});
			this.owner.update_listening(false, true);
		}
	}
}

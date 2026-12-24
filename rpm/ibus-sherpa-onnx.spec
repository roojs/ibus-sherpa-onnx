# Fedora package for the IBus sherpa-onnx speech engine.
#
# CI (and local) build after installing libsherpa-onnx-c-api(-devel) from
# https://github.com/roojs/sherpa-onnx/releases

Name:           ibus-sherpa-onnx
Version:        0.3.10
Release:        1%{?dist}
Summary:        IBus speech dictation engine using sherpa-onnx
License:        LGPLv3+
URL:            https://github.com/roojs/ibus-sherpa-onnx
Source0:        %{name}-%{version}.tar.gz

BuildRequires:  meson
BuildRequires:  ninja-build
BuildRequires:  gcc
BuildRequires:  gcc-c++
BuildRequires:  pkgconf-pkg-config
BuildRequires:  vala
BuildRequires:  glib2-devel
BuildRequires:  ibus-devel
BuildRequires:  gstreamer1-devel
BuildRequires:  gstreamer1-plugins-base-devel
BuildRequires:  gtk4-devel
BuildRequires:  libadwaita-devel
BuildRequires:  libsoup3-devel
BuildRequires:  json-glib-devel
BuildRequires:  libarchive-devel
BuildRequires:  libicu-devel
BuildRequires:  libgee-devel
BuildRequires:  at-spi2-core-devel
BuildRequires:  rapidfuzz-cpp-devel
BuildRequires:  libsherpa-onnx-c-api-devel >= 2.0.4
BuildRequires:  chrpath

Requires:       ibus
Requires:       libsherpa-onnx-c-api >= 2.0.4
Requires:       gstreamer1-plugins-good
Requires:       gstreamer1-plugins-base
Requires:       gstreamer1-plugin-pipewire
Requires:       polkit
Requires:       gtk4
Requires:       libadwaita
Requires:       libsoup3
Requires:       libarchive
Requires:       json-glib
Requires:       libgee
Requires:       libicu
Requires:       at-spi2-core

%description
Local streaming speech-to-text as an IBus input method, powered by
sherpa-onnx (Nemotron online transducer).

Install this package, then run ibus-setup-sherpa-onnx to pick a model.
Preferences downloads/extracts the model, installs it under
/usr/share/ibus-sherpa-onnx/models/ via polkit, and activates the IME.

ASR model weights are not included (~440 MB); download via Preferences.

%prep
%autosetup -n %{name}-%{version}

%build
%meson
%meson_build

%install
%meson_install
# sherpa-onnx.pc injects -Wl,-rpath,/usr/lib; Fedora check-rpaths rejects that.
chrpath --delete %{buildroot}%{_libexecdir}/ibus-engine-sherpa-onnx || :
chrpath --delete %{buildroot}%{_libexecdir}/ibus-setup-sherpa-onnx || :

%postun
if [ "$1" -eq 0 ]; then
	echo "ibus-sherpa-onnx: run 'ibus restart' (or log out) so the session drops the engine."
fi

%files
%license debian/copyright
%doc README.md CHANGELOG
%{_libexecdir}/ibus-engine-sherpa-onnx
%{_libexecdir}/ibus-setup-sherpa-onnx
%{_libexecdir}/ibus-sherpa-onnx-install-model
%{_bindir}/ibus-setup-sherpa-onnx
%{_datadir}/ibus/component/sherpa-onnx.xml
%{_datadir}/applications/ibus-setup-sherpa-onnx.desktop
%{_datadir}/applications/org.roojs.ibus-sherpa-onnx.desktop
%{_datadir}/ibus-sherpa-onnx/
%{_datadir}/polkit-1/actions/org.roojs.ibus-sherpa-onnx.policy

%changelog
* Thu Dec 24 2026 Alan Knowles <alan@roojs.com> - 0.3.10-1
- Require sherpa-onnx 2.0.4 or newer.

* Wed Oct 21 2026 Alan Knowles <alan@roojs.com> - 0.3.9-1
- Session-bus listen example under /usr/share/ibus-sherpa-onnx/examples.

* Thu Oct 1 2026 Alan Knowles <alan@roojs.com> - 0.3.8-1
- Debug logging and the Debug tab stay off until Turn debugging on.

* Sat Sep 26 2026 Alan Knowles <alan@roojs.com> - 0.3.7-1
- On a pause, feed silence so the 1120 ms chunk emits the last word.

* Thu Sep 24 2026 Alan Knowles <alan@roojs.com> - 0.3.6-1
- Commit a phrase after ~0.5 s quiet; flush the recognizer tail on mic stop.

* Sat Aug 22 2026 Alan Knowles <alan@roojs.com> - 0.3.5-1
- Share one recognizer per engine process (stop leaking a model per context).

* Wed Aug 19 2026 Alan Knowles <alan@roojs.com> - 0.3.4-1
- Focus-out PREEDIT_COMMIT then clear; reset discards leftover partial.

* Sat Aug 15 2026 Alan Knowles <alan@roojs.com> - 0.3.3-1
- PCM quiet endpoint chopper; debug recordings compile-optional.

* Sat Aug 08 2026 Alan Knowles <alan@roojs.com> - 0.3.0-1
- Worker-thread ASR queue; drop webrtcdsp AGC; IBSO namespace.

* Fri Aug 07 2026 Alan Knowles <alan@roojs.com> - 0.2.0-1
- Multilingual engines, packs.ini, ICU language labels, notification desktop.

* Fri Aug 07 2026 Alan Knowles <alan@roojs.com> - 0.1.0-1
- Initial Fedora package.

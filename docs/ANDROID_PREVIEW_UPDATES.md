# Android preview updates
The preview/pip-mobile branch advances only after the mobile pipeline passes mesh validation and Godot import/startup smoke checks. It initially points to the previously phone-tested 256 candidate. The workflow excludes Blender source files from its temporary test project and bounds Godot import/startup time. The timeout diagnosis is provisional because in-progress logs were unavailable.

The ntfy notification and Termux listener have been retired. The preview branch remains the validated delivery source. Until a launcher shortcut is installed, close Godot and use a manual update against the preview branch. No background service is required.

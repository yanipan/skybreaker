@tool
extends EditorPlugin
## Android half of the co-op invite links (1.1.1). Adds an exported activity-alias
## with two intent filters to the gradle build's manifest at export time:
##   https://playskybreaker.shimonster.com/join...  (App Link, autoVerify: needs
##       /.well-known/assetlinks.json on that host with the Play signing key's SHA-256)
##   skybreaker://join...                         (custom scheme)
## The alias targets Godot's .GodotApp activity (launchMode singleInstancePerTask in
## the 4.6.3 template), so a running game gets the link through onNewIntent, which
## calls setIntent; scripts/net/DeepLink.gd reads the intent. Needs
## gradle_build/use_gradle_build=true (the manifest hook only applies to gradle builds).

var _export: EditorExportPlugin = null


func _enter_tree() -> void:
	_export = DeepLinkExport.new()
	add_export_plugin(_export)


func _exit_tree() -> void:
	if _export != null:
		remove_export_plugin(_export)
	_export = null


class DeepLinkExport extends EditorExportPlugin:
	const HOST := "playskybreaker.shimonster.com"
	const SCHEME := "skybreaker"

	func _get_name() -> String:
		return "SkybreakerDeepLink"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_manifest_application_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
		return """
        <activity-alias
            android:name=".DeepLinkAlias"
            android:targetActivity=".GodotApp"
            android:exported="true">
            <intent-filter android:autoVerify="true">
                <action android:name="android.intent.action.VIEW" />
                <category android:name="android.intent.category.DEFAULT" />
                <category android:name="android.intent.category.BROWSABLE" />
                <data android:scheme="https" android:host="%s" android:pathPrefix="/join" />
            </intent-filter>
            <intent-filter>
                <action android:name="android.intent.action.VIEW" />
                <category android:name="android.intent.category.DEFAULT" />
                <category android:name="android.intent.category.BROWSABLE" />
                <data android:scheme="%s" android:host="join" />
            </intent-filter>
        </activity-alias>
""" % [HOST, SCHEME]

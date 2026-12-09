"""Adds the Android permissions, services and Gradle tweaks this app needs.

Run after `flutter create --platforms android .` (the GitHub workflow does this).
Safe to run more than once.
"""
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent
ANDROID = ROOT / "android"

# --- AndroidManifest.xml -------------------------------------------------
manifest = ANDROID / "app/src/main/AndroidManifest.xml"
s = manifest.read_text()

perms = [
    "android.permission.READ_SMS",
    "android.permission.RECEIVE_SMS",
    "android.permission.RECORD_AUDIO",
    "android.permission.INTERNET",
]
block = "".join(
    f'    <uses-permission android:name="{p}"/>\n' for p in perms if p not in s
)
if "android.speech.RecognitionService" not in s:
    block += (
        "    <queries>\n"
        "        <intent>\n"
        '            <action android:name="android.speech.RecognitionService"/>\n'
        "        </intent>\n"
        "    </queries>\n"
    )
s = s.replace("<application", block + "    <application", 1) if block else s

if "notification.listener.service.NotificationListener" not in s:
    service = (
        '        <service android:label="Daily Expense"\n'
        '            android:name="notification.listener.service.NotificationListener"\n'
        '            android:permission="android.permission.BIND_NOTIFICATION_LISTENER_SERVICE"\n'
        '            android:exported="true">\n'
        "            <intent-filter>\n"
        '                <action android:name="android.service.notification.NotificationListenerService"/>\n'
        "            </intent-filter>\n"
        "        </service>\n"
    )
    s = s.replace("</application>", service + "    </application>", 1)

s = re.sub(r'(<application[^>]*?android:label=")[^"]*(")', r"\1Daily Expense\2", s, count=1, flags=re.S)
manifest.write_text(s)

# --- Gradle: namespace for older plugins, minSdk 23 ------------------------
NS_KTS = """subprojects {
    plugins.withId("com.android.library") {
        val androidExt = extensions.getByType(com.android.build.gradle.LibraryExtension::class.java)
        if (androidExt.namespace == null) {
            androidExt.namespace = project.group.toString()
        }
    }
}

"""
NS_GROOVY = """subprojects {
    plugins.withId("com.android.library") {
        if (project.android.namespace == null) {
            project.android.namespace = project.group.toString()
        }
    }
}

"""
for name, snippet in (("build.gradle.kts", NS_KTS), ("build.gradle", NS_GROOVY)):
    f = ANDROID / name
    if f.exists():
        t = f.read_text()
        if "plugins.withId(\"com.android.library\")" not in t:
            f.write_text(snippet + t)

for name in ("app/build.gradle.kts", "app/build.gradle"):
    f = ANDROID / name
    if f.exists():
        t = f.read_text()
        t = re.sub(r"minSdk\s*=\s*flutter\.minSdkVersion", "minSdk = 23", t)
        t = re.sub(r"minSdkVersion\s+flutter\.minSdkVersion", "minSdkVersion 23", t)
        f.write_text(t)

props = ANDROID / "gradle.properties"
p = props.read_text() if props.exists() else ""
if "kotlin.jvm.target.validation.mode" not in p:
    props.write_text(p.rstrip("\n") + "\nkotlin.jvm.target.validation.mode=IGNORE\n")

print("Android project patched.")

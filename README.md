# Uber APK Signer
A tool that helps to sign, [zip aligning](https://developer.android.com/studio/command-line/zipalign.html) and verifying
multiple Android application packages (APKs) with either debug or provided release certificates (or multiple). It
supports [v1, v2](https://developer.android.com/about/versions/nougat/android-7.0.html#apk_signature_v2), [v3 Android signing scheme](https://source.android.com/security/apksigning/v3)
and  [v4 Android signing scheme](https://source.android.com/security/apksigning/v4). Easy and convenient debug signing
with embedded debug keystore. Automatically verifies signature and zipalign after every signing.

[![GitHub release](https://img.shields.io/github/release/steven-ahfu/uber-apk-signer.svg)](https://github.com/steven-ahfu/uber-apk-signer/releases/latest)
[![Github Actions](https://github.com/steven-ahfu/uber-apk-signer/actions/workflows/build_deploy.yml/badge.svg)](https://github.com/steven-ahfu/uber-apk-signer/actions)

Main features:

* zipalign, (re)signing and verifying of multiple APKs in one step
* verify signature (with hash check) and zipalign of multiple APKs in one step
* built-in zipalign & debug keystore for convenient usage
* supports v1, v2, v3 and v4 android apk singing scheme
* support for multiple signatures for one APK
* crypto/signing code relied upon official implementation

Basic usage:

    java -jar uber-apk-signer-1.5.0.jar --apks /path/to/apks

This should run on any Windows, Mac or Linux machine where JDK 17+ is installed. 

### Requirements

* JDK 17+
* Currently on Linux 32bit: zipalign must be set in `PATH`

## Download

[Grab jar from the latest Release](https://github.com/steven-ahfu/uber-apk-signer/releases/latest)

## Updating the vendored build-tools

This tool bundles its own copy of Google's `apksigner`/`zipalign` (from the Android SDK
build-tools) so users don't need the full SDK installed. The version is centralized in:

* `pom.xml` - `buildtools.version` / `buildtools.version.dotted` properties
* `ZipAlignExecutor.java` - `BUILT_IN_VERSION` constant (must match the pom property)

To bump to a newer build-tools release, run (on a machine with internet access):

    ./scripts/update-buildtools.sh 37.0.0

then update the two version references above to match, and rebuild.

## Demo

[![asciicast](https://asciinema.org/a/91092.png)](https://asciinema.org/a/91092)

## Command Line Interface

    -a,--apks <file/folder>           Can be a single apk or a folder containing multiple apks. These are used
                                      as source for zipalining/signing/verifying. It is also possible to
                                      provide multiple locations space seperated (can be mixed file folder):
                                      '/apk /apks2 my.apk'. Folder will be checked non-recursively.
       --allowResign                  If this flag is set, the tool will not show error on signed apks, but
                                      will sign them with the new certificate (therefore removing the old
                                      one).
       --debug                        Prints additional info for debugging.
       --dryRun                       Check what apks would be processed without actually doing anything.
    -h,--help                         Prints help docs.
       --ks <keystore>                The keystore file. If this isn't provided, will tryto sign with a debug
                                      keystore. The debug keystore will be searched in the same dir as
                                      execution and 'user_home/.android' folder. If it is not found there a
                                      built-in keystore will be used for convenience. It is possible to pass
                                      one or multiple keystores. The syntax for multiple params is
                                      '<index>=<keystore>' for example: '1=keystore.jks'. Must match the
                                      parameters of --ksAlias.
       --ksAlias <alias>              The alias of the used key in the keystore. Must be provided if --ks is
                                      provided. It is possible to pass one or multiple aliases for multiple
                                      keystore configs. The syntax for multiple params is '<index>=<alias>'
                                      for example: '1=my-alias'. Must match the parameters of --ks.
       --ksDebug <keystore>           Same as --ks parameter but with a debug keystore. With this option the
                                      default keystore alias and passwords are used and any arguments relating
                                      to these parameter are ignored.
       --ksKeyPass <password>         The password for the key. If this is not provided, caller will get a
                                      user prompt to enter it. It is possible to pass one or multiple
                                      passwords for multiple keystore configs. The syntax for multiple params
                                      is '<index>=<password>'. Must match the parameters of --ks.
       --ksPass <password>            The password for the keystore. If this is not provided, caller will get
                                      a user prompt to enter it. It is possible to pass one or multiple
                                      passwords for multiple keystore configs. The syntax for multiple params
                                      is '<index>=<password>'. Must match the parameters of --ks.
    -l,--lineage <path>               The lineage file for apk signer schema v3 if more then 1 signature is
                                      used. See here https://bit.ly/2mh6iAC for more info.
    -o,--out <path>                   Where the aligned/signed apks will be copied to. Must be a folder. Will
                                      create, if it does not exist.
       --overwrite                    Will overwrite/delete the apks in-place
       --skipZipAlign                 Skips zipAlign process. Also affects verify.
    -v,--version                      Prints current version.
       --verbose                      Prints more output, especially useful for sign verify.
       --verifySha256 <cert-sha256>   Provide one or multiple sha256 in string hex representation (ignoring
                                      case) to let the tool check it against hashes of the APK's certificate
                                      and use it in the verify process. All given hashes must be present in
                                      the signature to verify e.g. if 2 hashes are given the apk must have 2
                                      signatures with exact these hashes (providing only one hash, even if it
                                      matches one cert, will fail).
    -y,--onlyVerify                   If this is passed, the signature and alignment is only verified.
       --zipAlignPath <path>          Pass your own zipalign executable. If this is omitted the built-in
                                      version is used (available for win, mac and linux)

### Examples

Provide your own out directory for signed apks

    java -jar uber-apk-signer-1.5.0.jar -a /path/to/apks --out /path/to/apks/out

Only verify the signed apks

    java -jar uber-apk-signer-1.5.0.jar -a /path/to/apks --onlyVerify

Sign with your own release keystore

    java -jar uber-apk-signer-1.5.0.jar -a /path/to/apks --ks /path/release.jks --ksAlias my_alias

Provide your own zipalign executable

    java -jar uber-apk-signer-1.5.0.jar -a /path/to/apks --zipAlignPath /sdk/build-tools/37.0.0/zipalign

Provide your own location of your debug keystore

    java -jar uber-apk-signer-1.5.0.jar -a /path/to/apks --ksDebug /path/debug.jks

Sign with your multiple release keystores (see below on how to create a lineage file)

    java -jar uber-apk-signer-1.5.0.jar -a /path/to/apks --lineage /path/sig.lineage --ks 1=/path/release.jks 2=/path/release2.jks --ksAlias 1=my_alias1 2=my_alias2

Use multiple locations or files (will ignore duplicate files)

    java -jar uber-apk-signer-1.5.0.jar -a /path/to/apks /path2 /path3/select1.apk /path3/select2.apk

Provide your sha256 hash to check against the signature:

    java -jar uber-apk-signer-1.5.0.jar -a /path/to/apks --onlyVerify --verifySha256 ab318df27


### Process Return Value

This application will return `0` if every signing/verifying was successful, `1` if an error happens (e.g. wrong arguments) and `2` if at least 1 sign/verify process was not successful.

### Debug Signing Mode

If no keystore is provided the tool will try to automatically sign with a debug keystore. It will try to find on in the following locations (descending order):

* Keystore location provided with `--ksDebug`
* `debug.keystore` in the same directory as the jar executable
* `debug.keystore` found in the `/user_home/.android` folder
* Embedded `debug.keystore` packaged with the jar executable

A log message will indicate which one was chosen.

### Zipalign Executable

[`Zipalign`](https://developer.android.com/studio/command-line/zipalign.html) is a tool developed by Google to optimize zips (apks). It is needed if you want to upload it to the Playstore otherwise it is optional. By default, this tool will try to zipalign the apk, therefore it will need the location of the executable. If the path isn't passed in the command line interface, the tool checks if it is in `PATH` environment variable, otherwise it will try to use an embedded version of zipalign. 

Signing and verification use `zipalign -P 16` for uncompressed native libraries and 4-byte alignment for other uncompressed entries. A custom or PATH-installed zipalign must support `-P 16`. If `--skipZipAlign` is passed no executable is needed.

### v1, v2 and v3 Signing Scheme

[Android 7.0 introduces APK Signature Scheme v2](https://developer.android.com/about/versions/nougat/android-7.0.html#apk_signature_v2), a new app-signing scheme that offers faster app install times and more protection against unauthorized alterations to APK files. By default, Android Studio 2.2 and the Android Plugin for Gradle 2.2 sign your app using both APK Signature Scheme v2 and the traditional signing scheme, which uses JAR signing.

[APK Signature Scheme v2 is a whole-file signature scheme](https://source.android.com/security/apksigning/v2.html) that increases verification speed and strengthens integrity guarantees by detecting any changes to the protected parts of the APK. The older jarsigning is called v1 schema.

[APK Signature Scheme v3](https://source.android.com/security/apksigning/v3) is an extension to v2 which allows a new signature lineage feature for key rotation, which basically means it will be possible to change signature keys.

#### Signature Lineage File in Schema v3

This tool does not directly support the creation of lineage files as it is considered a task done very rarely. You can create a lineage file with a sequence of certificates with [Google's `apksigner rotate`](https://developer.android.com/studio/command-line/apksigner.html#options-sign-general) and apply it as `-- lineage` arguments when signing with multiple keystores:

    apksigner rotate --out sig.lineage \
        --old-signer --ks debug1.keystore --ks-key-alias androiddebugkey \
        --new-signer --ks debug2.keystore --ks-key-alias androiddebugkey

    java -jar uber-apk-signer-1.5.0.jar -a /path/to/apks --lineage sig.lineage (...)

## Signed Release Jar

Download the versioned JAR and its SHA-256 checksum from the same GitHub release. Use `jarsigner -verify uber-apk-signer-1.5.0.jar` to check the JAR signature.

Run `keytool -printcert -jarfile uber-apk-signer-1.5.0.jar` and check that the signer's SHA-256 certificate fingerprint matches the value below.

    89:C7:BF:22:CD:52:08:A5:5A:CD:A3:81:F2:61:BD:47:E9:4E:45:F1:11:F3:D9:C9:C8:37:C1:62:61:B7:AB:C3

## Build with Maven

Use the Maven wrapper to create a jar including all dependencies

    ./mvnw clean verify -DcommonConfig.jarSign.skip=true

### Quality and coverage checks

Maven verify runs Checkstyle and enforces at least 75% line coverage for the signer. The coverage report is available at `target/site/jacoco/index.html`.

## Tech-Stack

* Java 17 LTS
* Maven

# License

Copyright 2026 Uber APK Signer Contributors

Licensed under the Apache License, Version 2.0 (the "License");
you may not use this file except in compliance with the License.
You may obtain a copy of the License at

    http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.

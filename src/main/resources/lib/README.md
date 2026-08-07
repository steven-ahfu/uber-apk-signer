This directory must contain `apksigner_${buildtools.version}.jar`
(currently expected: `apksigner_36_0_0.jar`) before the project will build -
it's a `system`-scoped Maven dependency (see `pom.xml`) and the class it
provides (`com.android.apksigner.ApkSignerTool`) is called directly from
`SignTool.java`.

Populate it (and the matching zipalign binaries under
`src/main/resources/`) by running, from the repo root, on a machine with
internet access:

    ./scripts/update-buildtools.sh 36.0.0

See the "Updating the vendored build-tools" section in the top-level
README.md for details.

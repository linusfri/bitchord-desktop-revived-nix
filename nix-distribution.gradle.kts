
// Appended to desktopApp/build.gradle.kts by the Nix package: lays out the jars for a nixpkgs JDK launcher.
val nixDistribution by tasks.registering {
    val appJar = tasks.named<Jar>("jar").flatMap { it.archiveFile }
    val runtime = configurations.named("runtimeClasspath")
    val jvmArguments = compose.desktop.application.jvmArgs.toList()
    val mainClass = composeMainClass
    val distributionDir = layout.buildDirectory.dir("nix-distribution")
    inputs.file(appJar)
    inputs.files(runtime)
    inputs.property("jvmArguments", jvmArguments)
    inputs.property("mainClass", mainClass)
    outputs.dir(distributionDir)
    doLast {
        val root = distributionDir.get().asFile
        root.deleteRecursively()
        val lib = File(root, "lib")
        lib.mkdirs()
        // Prefixed with the Maven group, since artifacts from different groups can share a file name.
        runtime.get().incoming.artifacts.artifacts.forEach { artifact ->
            val id = artifact.id.componentIdentifier
            val group = (id as? org.gradle.api.artifacts.component.ModuleComponentIdentifier)?.group
            val name = if (group.isNullOrBlank()) artifact.file.name else "$group.${artifact.file.name}"
            artifact.file.copyTo(File(lib, name), overwrite = true)
        }
        appJar.get().asFile.copyTo(File(lib, "bitchord-app.jar"), overwrite = true)
        File(root, "jvm-args").writeText(jvmArguments.joinToString("\n"))
        File(root, "main-class").writeText(mainClass)
    }
}

import org.gradle.api.Project

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

fun Project.manifestPackageName(): String? {
    val manifestFile = file("src/main/AndroidManifest.xml")
    if (!manifestFile.exists()) {
        return null
    }

    val match = Regex("""package\s*=\s*"([^"]+)"""")
        .find(manifestFile.readText())

    return match?.groupValues?.getOrNull(1)
}

fun Project.configureNamespaceFallback() {
    val androidExtension = extensions.findByName("android") ?: return
    val getNamespace = androidExtension.javaClass.methods
        .firstOrNull { it.name == "getNamespace" }
    val setNamespace = androidExtension.javaClass.methods
        .firstOrNull { it.name == "setNamespace" && it.parameterTypes.size == 1 }

    val currentNamespace = getNamespace?.invoke(androidExtension) as? String
    if (!currentNamespace.isNullOrBlank() || setNamespace == null) {
        return
    }

    val fallbackNamespace = manifestPackageName() ?: group.toString()
    if (fallbackNamespace.isNotBlank()) {
        setNamespace.invoke(androidExtension, fallbackNamespace)
    }
}

fun Project.configureCompileSdkFallback() {
    val androidExtension = extensions.findByName("android") ?: return

    val getCompileSdk = androidExtension.javaClass.methods
        .firstOrNull { it.name == "getCompileSdk" && it.parameterTypes.isEmpty() }
    val setCompileSdk = androidExtension.javaClass.methods
        .firstOrNull { it.name == "setCompileSdk" && it.parameterTypes.size == 1 }
    val setCompileSdkVersion = androidExtension.javaClass.methods
        .firstOrNull { it.name == "setCompileSdkVersion" && it.parameterTypes.size == 1 }

    val currentCompileSdk = (getCompileSdk?.invoke(androidExtension) as? Int) ?: 0
    val targetCompileSdk = 35

    if (currentCompileSdk >= targetCompileSdk) {
        return
    }

    when {
        setCompileSdk != null -> setCompileSdk.invoke(androidExtension, targetCompileSdk)
        setCompileSdkVersion != null -> setCompileSdkVersion.invoke(
            androidExtension,
            targetCompileSdk,
        )
    }
}

subprojects {
    plugins.withId("com.android.application") {
        configureNamespaceFallback()
        configureCompileSdkFallback()
    }
    plugins.withId("com.android.library") {
        configureNamespaceFallback()
        configureCompileSdkFallback()
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}

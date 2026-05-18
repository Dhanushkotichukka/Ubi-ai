allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")

    // Workaround for isar_flutter_libs missing namespace in AGP 8+
    if (project.name == "isar_flutter_libs") {
        val setNamespace = {
            val android = project.extensions.findByName("android")
            if (android != null) {
                try {
                     val method = android.javaClass.getMethod("setNamespace", String::class.java)
                     method.invoke(android, "dev.isar.isar_flutter_libs")
                     println("Forcefully set namespace for isar_flutter_libs")
                } catch (e: Exception) {
                     println("Could not set namespace for isar_flutter_libs: $e")
                }
            }
        }
        
        if (project.state.executed) {
            setNamespace()
        } else {
            project.afterEvaluate { setNamespace() }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}

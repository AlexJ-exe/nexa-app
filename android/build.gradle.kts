// Dynamic Groovy patch for legacy plugins calling jcenter() in Gradle 8+
try {
    groovy.lang.GroovyShell().evaluate("""
        org.gradle.api.artifacts.dsl.RepositoryHandler.metaClass.jcenter = { ->
            delegate.mavenCentral()
        }
    """)
} catch (e: Exception) {
}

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
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}

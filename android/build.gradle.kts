import java.io.File

buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        classpath("com.google.gms:google-services:4.4.2")
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

rootProject.buildDir = File("../build")

subprojects {
    buildDir = File(rootProject.buildDir, name)

     evaluationDependsOn(":app") // <-- Comment out or delete this
}


tasks.register<Delete>("clean") {
    delete(rootProject.buildDir)
}

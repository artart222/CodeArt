plugins {
    kotlin("jvm") version "2.2.0"
    application
}

repositories { mavenCentral() }

application { mainClass.set("AppKt") }

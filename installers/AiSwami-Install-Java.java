
// ═══════════════════════════════════════════════════════════
//  AI SWAMI — Java Desktop Wrapper (JavaFX WebView)
//  Creator: G.T. Burden | Blueflame Enterprise
//  Restricted: Creator/Developer & Designees Only
// ═══════════════════════════════════════════════════════════
//
// This Java wrapper loads the AI Swami production build
// inside a JavaFX WebView for desktop deployment.
//
// Prerequisites: JDK 17+, JavaFX SDK

import javafx.application.Application;
import javafx.scene.Scene;
import javafx.scene.web.WebView;
import javafx.scene.web.WebEngine;
import javafx.stage.Stage;
import java.io.File;

public class AiSwamiLauncher extends Application {

    @Override
    public void start(Stage primaryStage) {
        WebView webView = new WebView();
        WebEngine engine = webView.getEngine();

        // Load from local dist/ build
        File indexFile = new File("dist/index.html");
        if (indexFile.exists()) {
            engine.load(indexFile.toURI().toString());
        } else {
            // Fallback: load from hosted URL
            engine.load("https://aiswami.ai");
        }

        Scene scene = new Scene(webView, 1280, 800);
        primaryStage.setTitle("AI Swami — Knowledge Oracle");
        primaryStage.setScene(scene);
        primaryStage.show();
    }

    public static void main(String[] args) {
        launch(args);
    }
}

// ═══════════════════════════════════════════════════════════
//  Compile & Run:
//    javac --module-path /path/to/javafx-sdk/lib \
//          --add-modules javafx.web AiSwamiLauncher.java
//    java --module-path /path/to/javafx-sdk/lib \
//         --add-modules javafx.web AiSwamiLauncher
// ═══════════════════════════════════════════════════════════

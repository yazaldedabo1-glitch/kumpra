{{flutter_js}}
{{flutter_build_config}}

// L'app s'affiche dans #app (plein écran sur téléphone, cadre sur ordinateur).
// Pas de service worker : la préversion doit toujours montrer la dernière version.
_flutter.loader.load({
  onEntrypointLoaded: async function (engineInitializer) {
    const appRunner = await engineInitializer.initializeEngine({
      hostElement: document.querySelector('#app'),
    });
    document.querySelector('#loading')?.remove();
    await appRunner.runApp();
  },
});

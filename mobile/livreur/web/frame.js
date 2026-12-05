// Sur ordinateur, place la zone de l'app dans le cadre du téléphone.
(function () {
  var stage = document.getElementById('stage');
  var app = document.getElementById('app');
  if (getComputedStyle(stage).display !== 'none') stage.appendChild(app);
})();

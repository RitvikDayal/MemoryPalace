// Grows the hero graph once on load and adds a copy button to the install line.
// The page works without this file: the graph is drawn in full and the command is selectable.
(function () {
  var graph = document.getElementById('graph');
  var calm = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  if (graph && !calm) graph.classList.add('grow');

  var code = document.getElementById('install-line');
  if (!code || !navigator.clipboard) return;
  var button = document.createElement('button');
  button.type = 'button';
  button.textContent = 'Copy';
  button.setAttribute('aria-label', 'Copy the install command');
  button.addEventListener('click', function () {
    navigator.clipboard.writeText(code.textContent).then(function () {
      button.textContent = 'Copied';
      setTimeout(function () { button.textContent = 'Copy'; }, 1500);
    }, function () {
      button.textContent = 'Select and copy';
    });
  });
  code.parentNode.appendChild(button);
})();

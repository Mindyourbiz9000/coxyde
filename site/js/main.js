(function () {
  var year = document.getElementById("year");
  if (year) year.textContent = new Date().getFullYear();

  // Visionneuse : toutes les photos de la page (boutons .shot), dans l'ordre.
  var shots = Array.prototype.slice.call(document.querySelectorAll(".shot[data-full]"));
  var viewer = document.getElementById("viewer");
  if (!viewer || !shots.length) return;

  var img = viewer.querySelector("img");
  var cap = viewer.querySelector(".v-cap");
  var count = viewer.querySelector(".v-count");
  var closeBtn = viewer.querySelector(".v-close");
  var current = 0;
  var opener = null;

  function show(i) {
    current = (i + shots.length) % shots.length;
    var s = shots[current];
    img.src = s.dataset.full;
    img.alt = s.dataset.caption || "";
    cap.textContent = s.dataset.caption || "";
    count.textContent = (current + 1) + " / " + shots.length;
  }

  function open(i) {
    opener = document.activeElement;
    show(i);
    viewer.hidden = false;
    document.body.style.overflow = "hidden";
    closeBtn.focus();
  }

  function close() {
    viewer.hidden = true;
    document.body.style.overflow = "";
    if (opener) opener.focus();
  }

  shots.forEach(function (s, i) {
    s.addEventListener("click", function () { open(i); });
  });

  closeBtn.addEventListener("click", close);
  viewer.querySelector(".v-prev").addEventListener("click", function () { show(current - 1); });
  viewer.querySelector(".v-next").addEventListener("click", function () { show(current + 1); });
  viewer.addEventListener("click", function (e) {
    if (e.target === viewer || e.target.tagName === "FIGURE") close();
  });

  document.addEventListener("keydown", function (e) {
    if (viewer.hidden) return;
    if (e.key === "Escape") close();
    else if (e.key === "ArrowLeft") show(current - 1);
    else if (e.key === "ArrowRight") show(current + 1);
    else if (e.key === "Tab") {
      // Garde le focus dans la visionneuse
      var f = viewer.querySelectorAll("button");
      var first = f[0], last = f[f.length - 1];
      if (e.shiftKey && document.activeElement === first) { e.preventDefault(); last.focus(); }
      else if (!e.shiftKey && document.activeElement === last) { e.preventDefault(); first.focus(); }
    }
  });

  // Glisser du doigt pour passer d'une photo à l'autre
  var x0 = null, y0 = null;
  viewer.addEventListener("touchstart", function (e) {
    x0 = e.touches[0].clientX; y0 = e.touches[0].clientY;
  }, { passive: true });
  viewer.addEventListener("touchend", function (e) {
    if (x0 === null) return;
    var dx = e.changedTouches[0].clientX - x0;
    var dy = e.changedTouches[0].clientY - y0;
    x0 = null;
    if (Math.abs(dx) > 50 && Math.abs(dx) > Math.abs(dy)) show(current + (dx < 0 ? 1 : -1));
  }, { passive: true });
})();

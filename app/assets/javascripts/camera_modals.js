// Camera modal: fetch camera partial and show Bootstrap modal.
(function() {
  function onClick(e) {
    var link = e.target.closest && e.target.closest(".camera-modal-link");
    if (!link) return;
    e.preventDefault();
    var url = link.dataset.url || link.getAttribute("href");
    if (!url) return;

    fetch(url, { headers: { "X-Requested-With": "XMLHttpRequest" } })
      .then(function(response) {
        if (!response.ok) throw new Error("Request failed with status " + response.status);
        return response.text();
      })
      .then(function(html) {
        var temp = document.createElement("div");
        temp.innerHTML = html;
        var modalEl = temp.querySelector(".modal");
        if (!modalEl) return;
        var id = modalEl.id;

        var existing = document.getElementById(id);
        if (existing) existing.remove();

        modalEl.addEventListener("hidden.bs.modal", function() {
          modalEl.remove();
        }, { once: true });

        document.body.appendChild(modalEl);

        var modal = new bootstrap.Modal(modalEl);
        modal.show();
      })
      .catch(function(err){ console.error("Failed to load camera modal", err); });
  }

  document.addEventListener("click", onClick);
})();

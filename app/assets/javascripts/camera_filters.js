// Live filter updates for the cameras index offcanvas.
(function() {
  var textDebounceTimer = null;

  function getFilterForm() {
    return document.getElementById("camera-filter-form");
  }

  function hasActiveFilters(form) {
    if (!form) return false;

    var hasChecked = form.querySelector('input[type="checkbox"][name^="filter["]:checked');
    if (hasChecked) return true;

    var textField = form.querySelector('input[name="filter[text]"]');
    return !!(textField && textField.value.trim() !== "");
  }

  function updateFiltersBadge(form) {
    setFiltersBadgeVisible(hasActiveFilters(form));
  }

  function setFiltersBadgeVisible(visible) {
    var badge = document.getElementById("filters-active-badge");
    if (!badge) return;

    badge.classList.toggle("d-none", !visible);
  }

  function updateAvailableOptions(form, availableOptions) {
    if (!form || !availableOptions) return;

    updateGroupAvailability(form, "soc", availableOptions.soc || []);
    updateGroupAvailability(form, "image_sensor", availableOptions.image_sensor || []);
    updateGroupAvailability(form, "wireless_module", availableOptions.wireless_module || []);
  }

  function updateGroupAvailability(form, key, availableValues) {
    var availableSet = new Set(availableValues);
    var selector = 'input[type="checkbox"][name="filter[' + key + '][]"]';

    form.querySelectorAll(selector).forEach(function(input) {
      var disabled = !input.checked && !availableSet.has(input.value);
      input.disabled = disabled;

      var row = input.closest(".form-check");
      if (!row) return;

      row.classList.toggle("filter-option-disabled", disabled);

      var label = row.querySelector(".form-check-label");
      if (!label) return;

      label.classList.toggle("text-secondary", disabled);
      label.classList.toggle("opacity-50", disabled);
    });
  }

  function requestPayloadFor(form) {
    var payload = new FormData(form);
    var textValue = payload.get("filter[text]");

    if (textValue === null || textValue.toString().trim() === "") {
      payload.delete("filter[text]");
    } else {
      payload.set("filter[text]", textValue.toString().trim());
    }

    return payload;
  }

  function refreshResults(form) {
    var requestUrl = form.getAttribute("action") || window.location.pathname;
    var payload = requestPayloadFor(form);

    return fetch(requestUrl, {
      method: "POST",
      headers: {
        "X-Requested-With": "XMLHttpRequest",
        "Accept": "application/json"
      },
      body: payload
    })
      .then(function(response) {
        if (!response.ok) throw new Error("Request failed with status " + response.status);
        return response.json();
      })
      .then(function(payload) {
        var container = document.getElementById("camera-filter-results");
        if (container && payload.results_html !== undefined) {
          container.innerHTML = payload.results_html;
          document.dispatchEvent(new CustomEvent("cameraCards:updated", {
            detail: { container: container }
          }));
        }

        updateAvailableOptions(form, payload.available_filter_options);

        if (typeof payload.filters_applied === "boolean") {
          setFiltersBadgeVisible(payload.filters_applied);
        } else {
          updateFiltersBadge(form);
        }
      })
      .catch(function(err) { console.error("Failed to refresh camera filter results", err); });
  }

  function scheduleTextRefresh(form) {
    if (textDebounceTimer) window.clearTimeout(textDebounceTimer);
    textDebounceTimer = window.setTimeout(function() {
      refreshResults(form);
      textDebounceTimer = null;
    }, 250);
  }

  function onFilterInputChange(e) {
    var form = getFilterForm();
    if (!form || !form.contains(e.target)) return;

    if (e.target.matches('input[type="checkbox"][name^="filter["]')) {
      refreshResults(form);
    }
  }

  function onFilterTextInput(e) {
    var form = getFilterForm();
    if (!form || !form.contains(e.target)) return;

    if (e.target.matches('input[name="filter[text]"]')) {
      scheduleTextRefresh(form);
    }
  }

  function onFilterSubmit(e) {
    var form = getFilterForm();
    if (!form || e.target !== form) return;

    e.preventDefault();
    refreshResults(form);
  }

  function onFilterClear(e) {
    var clearLink = e.target.closest && e.target.closest("#camera-filter-clear");
    if (!clearLink) return;

    var form = getFilterForm();
    if (!form) return;

    e.preventDefault();

    if (textDebounceTimer) {
      window.clearTimeout(textDebounceTimer);
      textDebounceTimer = null;
    }

    form.querySelectorAll('input[type="checkbox"][name^="filter["]').forEach(function(input) {
      input.checked = false;
    });

    var textField = form.querySelector('input[name="filter[text]"]');
    if (textField) textField.value = "";

    refreshResults(form);
  }

  document.addEventListener("change", onFilterInputChange);
  document.addEventListener("input", onFilterTextInput);
  document.addEventListener("submit", onFilterSubmit);
  document.addEventListener("click", onFilterClear);
})();

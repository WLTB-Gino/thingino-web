(function() {
  function $(selector, root) {
    return (root || document).querySelector(selector);
  }

  function $$(selector, root) {
    return Array.from((root || document).querySelectorAll(selector));
  }

  function onPageLoad(callback) {
    document.addEventListener("DOMContentLoaded", callback);
    document.addEventListener("turbo:load", callback);
  }

  function animateCopyFeedback(element, backgroundColor, color) {
    element.animate({
      backgroundColor: backgroundColor,
      color: color || "#000000"
    }, 250);
  }

  function initializeRamCalculator() {
    const root = $("[data-tool='ramcalc']");
    if (!root || root.dataset.initialized === "true") return;

    root.dataset.initialized = "true";

    let totalmem = 0;

    function recalculate() {
      const threshold = $("#threshold", root);
      const osmem = Number(threshold.value || totalmem);
      const rmem = totalmem - osmem;
      const rmemOffset = (osmem * 1024 * 1024).toString(16).toUpperCase();

      $("#totalmem", root).textContent = totalmem;
      $("#osmem", root).textContent = osmem;
      $("#osmem_offset", root).textContent = "0";
      $("#rmem", root).textContent = rmem;
      $("#rmem_offset", root).textContent = rmemOffset;
      $("#linux_commands", root).textContent = "fw_setenv osmem " + osmem + "M@0x0; fw_setenv rmem " + rmem + "M@0x" + rmemOffset + "; reboot";
      $("#uboot_commands", root).textContent = "setenv osmem " + osmem + "M@0x0; setenv rmem " + rmem + "M@0x" + rmemOffset + "; saveenv; reset";
    }

    function updateTotalMemory() {
      totalmem = Number($("input[name='totalmem']:checked", root).dataset.size);
      const threshold = $("#threshold", root);
      threshold.max = totalmem;
      threshold.value = Math.floor(totalmem * 0.66);
      recalculate();
    }

    $$("input[name='totalmem']", root).forEach(function(element) {
      element.addEventListener("change", updateTotalMemory);
    });

    $("#threshold", root).addEventListener("input", recalculate);

    $$(".tool-page__copyable", root).forEach(function(element) {
      element.title = "Click to copy to clipboard";
      element.addEventListener("click", function(event) {
        const text = event.currentTarget.textContent;

        if (!navigator.clipboard) {
          const textArea = document.createElement("textarea");
          textArea.value = text;
          textArea.style.position = "fixed";
          textArea.style.left = "-999999px";
          textArea.style.top = "-999999px";
          document.body.appendChild(textArea);
          textArea.focus();
          textArea.select();

          if (document.execCommand("copy")) {
            animateCopyFeedback(event.currentTarget, "#ff8800");
          } else {
            animateCopyFeedback(event.currentTarget, "#ff0000", "#ffffff");
          }

          textArea.remove();
          return;
        }

        navigator.clipboard.writeText(text).then(function() {
          animateCopyFeedback(event.currentTarget, "#ff8800");
        }).catch(function() {
          animateCopyFeedback(event.currentTarget, "#ff0000", "#ffffff");
        });
      });
    });

    updateTotalMemory();
  }

  function initializeMtdCalculator() {
    const root = $("[data-tool='mtdcalc']");
    if (!root || root.dataset.initialized === "true") return;

    root.dataset.initialized = "true";

    const columns = [ "name", "size_user", "start", "end", "size_hex", "size_dec" ];
    const columnDescriptions = [ "partition name", "partition size", "first address", "last address", "size, hex", "size, bytes" ];
    const columnClasses = [ "name", "free", "hex ro", "hex ro", "hex ro", "dec ro" ];
    const partitions = [ "uboot", "env", "config", "kernel", "rootfs", "overlay", "extra1", "extra2", "extra3", "extra4", "extra5", "extra6", "extra7", "extra8" ];
    const partitionSizes = [ "256K", "64K", "192K", "", "", "", "", "", "", "", "", "", "", "" ];
    const palette = [ "#ff6961", "#ffb480", "#f8f38d", "#42d6a4", "#08cad1", "#59adf6", "#9d94ff", "#c780e8", "#3579a2", "#cf3dd5", "#19c8cd", "#bf4f98", "#3a3cab" ];
    const alignBlock = 32 * 1024;
    let flashSizeMb = 0;

    function isAligned(number) {
      return number % alignBlock === 0;
    }

    function formatNumber(number) {
      return number.toString().replace(/\B(?=(\d{3})+(?!\d))/g, ",");
    }

    function convertSize(partitionSize) {
      if ([ "", "0", "-" ].includes(partitionSize)) return partitionSize;

      let normalized = partitionSize.toString().toLowerCase();

      if (normalized.startsWith("0x")) {
        normalized = parseInt(normalized.replace(/^0x/, ""), 16);
      } else if (normalized.endsWith("m")) {
        normalized = Math.ceil(parseFloat(normalized.replace(/m$/, "")) * 1024 * 1024);
      } else if (normalized.endsWith("k")) {
        normalized = Math.ceil(parseFloat(normalized.replace(/k$/, "")) * 1024);
      } else {
        normalized = Math.ceil(parseFloat(normalized));
      }

      if (Number.isNaN(normalized) || normalized < 0) return "";

      return normalized;
    }

    function recalculate() {
      $("#oversize", root).classList.add("d-none");

      let mtdparts = "mtdparts=jz_sfc:";
      const flashSize = flashSizeMb * 1024 * 1024;
      let offsetDec = 0;
      let firstEmpty = 0;

      $$(".progress-bar", root).forEach(function(element) {
        element.style.width = "0";
      });

      $$("div.partition", root).forEach(function(element) {
        const partitionNumber = parseInt(element.dataset.number, 10);

        element.querySelectorAll("input.hex, input.dec").forEach(function(field) {
          field.value = "";
        });

        const partitionSizeInput = element.querySelector("div.size_user input");
        let partitionSize = convertSize(partitionSizeInput.value);
        let mtdpartsAddition = "";

        if (partitionSize === "") return;
        if (partitionSize === "0") partitionSize = 0;

        if (partitionSize === "-") {
          partitionSize = flashSize - firstEmpty;
          mtdpartsAddition = "-(" + $("#p" + partitionNumber + "name", root).value + ")";
        }

        if (isAligned(partitionSize)) {
          partitionSizeInput.title = "";
          partitionSizeInput.classList.remove("is-invalid");
        } else {
          partitionSizeInput.title = "Size is not aligned. Click to align.";
          partitionSizeInput.classList.add("is-invalid");
        }

        firstEmpty += partitionSize;

        const partitionStart = offsetDec;
        const partitionEnd = partitionStart + partitionSize - 1;

        if (partitionEnd > flashSize) {
          $("#oversize", root).classList.remove("d-none");
        }

        offsetDec += partitionSize;

        element.querySelector("div.start input").value = "0x" + partitionStart.toString(16).toUpperCase();
        element.querySelector("div.end input").value = "0x" + partitionEnd.toString(16).toUpperCase();
        element.querySelector("div.size_hex input").value = "0x" + partitionSize.toString(16).toUpperCase();
        element.querySelector("div.size_dec input").value = formatNumber(partitionSize);

        $("#pbp" + partitionNumber, root).style.width = ((partitionSize / flashSize) * 100) + "%";

        if (mtdpartsAddition === "") {
          mtdpartsAddition = Math.ceil(partitionSize / 1024) + "k(" + $("#p" + partitionNumber + "name", root).value + "),";
        }

        mtdparts += mtdpartsAddition;
      });

      $("#mtdparts", root).textContent = mtdparts;
    }

    function alignValue(event) {
      const element = event.currentTarget;
      element.value = Math.ceil(convertSize(element.value) / alignBlock) * alignBlock;
      recalculate();
    }

    function updateFlashSizeMb() {
      flashSizeMb = Number($("input[name='flash_size_mb']:checked", root).dataset.size);
      recalculate();
    }

    function populate() {
      const partitionsElement = $("#partitions", root);
      const progressElement = $("#progress", root);

      let html = "";

      partitions.forEach(function(name, partitionIndex) {
        html += "<div class=\"row row-cols-2 row-cols-md-3 row-cols-xl-6 partition\" data-number=\"" + partitionIndex + "\">";

        columns.forEach(function(column, columnIndex) {
          const css = columnClasses[columnIndex];
          const readOnly = columnIndex > 1 ? " readonly" : "";
          const tabIndex = columnIndex === 0 ? " tabindex=\"-1\"" : "";
          const value = columnIndex === 0 ? name : (columnIndex === 1 ? partitionSizes[partitionIndex] : "");

          html += "<div class=\"col mb-3 " + column + "\"><div class=\"form-floating\">" +
            "<input type=\"text\" id=\"p" + partitionIndex + column + "\"" + tabIndex +
            " class=\"form-control " + css + "\" value=\"" + value + "\"" + readOnly +
            " data-color=\"" + partitionIndex + "\">" +
            "<label class=\"form-label\" for=\"p" + partitionIndex + column + "\">" + columnDescriptions[columnIndex] + "</label>" +
            "</div></div>";
        });

        html += "</div>";
        progressElement.insertAdjacentHTML("beforeend",
          "<div class=\"progress-bar\" data-color=\"" + partitionIndex + "\" id=\"pbp" + partitionIndex +
          "\" role=\"progressbar\" aria-valuenow=\"0\" aria-valuemin=\"0\" aria-valuemax=\"100\"></div>");
      });

      partitionsElement.innerHTML = html;
    }

    $$("input[name='flash_size_mb']", root).forEach(function(element) {
      element.addEventListener("change", updateFlashSizeMb);
    });

    populate();
    updateFlashSizeMb();

    $$("input.free", root).forEach(function(element) {
      element.addEventListener("focus", function(event) {
        event.currentTarget.select();
      });

      element.addEventListener("change", recalculate);
    });

    $$("input.size_user", root).forEach(function(element) {
      element.addEventListener("click", function(event) {
        if (event.currentTarget.classList.contains("is-invalid")) {
          alignValue(event);
        }
      });
    });

    $$("input[readonly]", root).forEach(function(element) {
      element.tabIndex = -1;
    });

    $$("input[data-color]", root).forEach(function(element) {
      element.style.borderColor = palette[element.dataset.color];
    });

    $$("div.progress-bar[data-color]", root).forEach(function(element) {
      element.style.backgroundColor = palette[element.dataset.color];
    });

    recalculate();
  }

  function initializeTimer() {
    const root = $("[data-tool='timer']");
    if (!root || root.dataset.initialized === "true") return;

    root.dataset.initialized = "true";

    const timeElement = $("#time", root);
    const fpsElement = $("#fps", root);
    const times = [];
    let fps = 0;

    function refreshLoop() {
      window.requestAnimationFrame(function() {
        const now = performance.now();
        timeElement.textContent = Math.ceil(now);

        while (times.length > 0 && times[0] <= now - 1000) {
          times.shift();
        }

        times.push(now);
        fps = times.length;
        refreshLoop();
      });
    }

    refreshLoop();

    window.setInterval(function() {
      fpsElement.textContent = fps;
    }, 1000);
  }

  onPageLoad(function() {
    initializeRamCalculator();
    initializeMtdCalculator();
    initializeTimer();
  });
})();

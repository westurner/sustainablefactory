(function() {
    var storageAvailable = true;

    function readTreeState(key) {
        if (!storageAvailable) return null;
        try {
            return window.localStorage.getItem(key);
        } catch (error) {
            storageAvailable = false;
            console.warn('Toctree state could not be read from localStorage.', error);
            return null;
        }
    }

    function writeTreeState(key, value) {
        if (!storageAvailable) return;
        try {
            window.localStorage.setItem(key, value);
        } catch (error) {
            storageAvailable = false;
            console.warn('Toctree state could not be saved to localStorage.', error);
        }
    }

    function directChildList(item) {
        for (var index = 0; index < item.children.length; index += 1) {
            if (item.children[index].tagName === 'UL') return item.children[index];
        }
        return null;
    }

    function directChildLink(item) {
        for (var index = 0; index < item.children.length; index += 1) {
            if (item.children[index].tagName === 'A') return item.children[index];
        }
        return null;
    }

    function initializeTree(slider, wrapper, wrapperIndex) {
        var entries = [];
        var items = wrapper.querySelectorAll('li');

        Array.prototype.forEach.call(items, function(item, itemIndex) {
            var childList = directChildList(item);
            if (!childList) return;

            var link = directChildLink(item);
            var label = link ? link.textContent.trim().replace(/\s+/g, ' ') : 'section';
            var toggle = document.createElement('button');
            var storageKey = 'wrd-sphinx-theme-toctree-v1:' +
                encodeURIComponent(window.location.pathname) + ':' +
                wrapperIndex + ':' + itemIndex;

            toggle.type = 'button';
            toggle.className = 'wrd-toctree-toggle';
            item.classList.add('wrd-toctree-expandable');

            function setExpanded(expanded, persist) {
                item.classList.toggle('wrd-toctree-collapsed', !expanded);
                toggle.setAttribute('aria-expanded', String(expanded));
                toggle.setAttribute(
                    'aria-label',
                    (expanded ? 'Collapse ' : 'Expand ') + label
                );
                if (persist) writeTreeState(storageKey, expanded ? 'expanded' : 'collapsed');
            }

            toggle.addEventListener('click', function(event) {
                event.preventDefault();
                event.stopPropagation();
                setExpanded(toggle.getAttribute('aria-expanded') !== 'true', true);
            });

            item.insertBefore(toggle, item.firstChild);
            setExpanded(readTreeState(storageKey) !== 'collapsed', false);
            entries.push({
                setExpanded: setExpanded
            });
        });

        var expandAll = slider.querySelector('[data-wrd-toctree-expand-all]');
        var collapseAll = slider.querySelector('[data-wrd-toctree-collapse-all]');
        if (expandAll) {
            expandAll.addEventListener('click', function() {
                entries.forEach(function(entry) {
                    entry.setExpanded(true, true);
                });
            });
        }
        if (collapseAll) {
            collapseAll.addEventListener('click', function() {
                entries.forEach(function(entry) {
                    entry.setExpanded(false, true);
                });
            });
        }
    }

    function initToctreeLevelSliders() {
        var sliders = document.querySelectorAll('[data-wrd-toctree-level-slider]');
        var wrappers = document.querySelectorAll('.toctree-wrapper');

        Array.prototype.forEach.call(sliders, function(slider) {
            var wrapper = slider.nextElementSibling;
            if (!wrapper || !wrapper.matches('.toctree-wrapper')) return;

            initializeTree(
                slider,
                wrapper,
                Array.prototype.indexOf.call(wrappers, wrapper)
            );

            var input = slider.querySelector('input[type="range"]');
            var output = slider.querySelector('output');
            if (!input || !output) return;

            var entries = wrapper.querySelectorAll(
                '.toctree-l1, .toctree-l2, .toctree-l3, .toctree-l4, .toctree-l5, ' +
                '.toctree-l6, .toctree-l7, .toctree-l8, .toctree-l9'
            );

            function updateLevels() {
                var level = Number(input.value);
                output.textContent = String(level);
                input.setAttribute(
                    'aria-valuetext',
                    'Level ' + level + ' of ' + input.max
                );

                Array.prototype.forEach.call(entries, function(entry) {
                    var match = entry.className.match(/(?:^|\s)toctree-l([1-9])(?:\s|$)/);
                    if (match) entry.hidden = Number(match[1]) > level;
                });
            }

            input.addEventListener('input', updateLevels);
            updateLevels();
            slider.hidden = false;
        });
    }

    if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', initToctreeLevelSliders);
    } else {
        initToctreeLevelSliders();
    }
})();

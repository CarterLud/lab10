/*
	Group 42 PC Parts - small charts drawn in the browser, for reports.jsp.

	Charts.columns(element, rows, options)  vertical columns, e.g. sales per day
	Charts.bars(element, rows, options)     ranked horizontal bars, e.g. best-selling products

	rows: [{label: "NZXT H5 Flow", value: 94.99, detail: "1 unit"}]  (label and detail are shown with textContent, never as HTML)
	options:
		format(value)        the value as text, e.g. "$18.00" (tooltips, bar ends)
		axisFormat(value)    a y-axis tick, e.g. "$200" (columns only; defaults to format)
		shortLabel(label)    the label under a column (columns only; defaults to the label)
		longLabel(label)     the label in the tooltip (defaults to the label)
		href(row)            makes a bar's label a link (bars only)
		empty                text shown when there are no rows

	One colour for every mark (single series), set in css/site.css. Hover or keyboard focus on a mark shows a
	tooltip; the page's table view (reports.jsp) lists the same numbers for anyone who can't use the chart.
	Charts re-draw themselves when the window is resized.
*/
var Charts = (function () {
	'use strict';

	var SVG_NS = 'http://www.w3.org/2000/svg';
	var MAX_COLUMN = 24;    // widest a column may be (px); the rest of its slot is space
	var RADIUS = 4;         // rounded data end of a bar / column

	// ---------- Helpers ----------

	function svg(tag, attrs, parent) {
		var node = document.createElementNS(SVG_NS, tag);
		for (var name in attrs) node.setAttribute(name, attrs[name]);
		if (parent) parent.appendChild(node);
		return node;
	}

	function html(tag, className, parent, text) {
		var node = document.createElement(tag);
		if (className) node.className = className;
		if (text != null) node.textContent = text;
		if (parent) parent.appendChild(node);
		return node;
	}

	// A round step for about `count` gridlines up to max: 1, 2, 2.5 or 5 times a power of ten
	function niceStep(max, count) {
		var raw = max / count;
		var power = Math.pow(10, Math.floor(Math.log(raw) / Math.LN10));
		var n = raw / power;
		return (n <= 1 ? 1 : n <= 2 ? 2 : n <= 2.5 ? 2.5 : n <= 5 ? 5 : 10) * power;
	}

	function showEmpty(element, text) {
		html('p', 'chart-empty', element, text || 'No data for this period.');
	}

	// ---------- Tooltip (one, shared by every chart) ----------

	var tip = null;

	// Value first (strong), then what it is, then any detail
	function showTip(anchor, value, label, detail) {
		if (!tip) {
			tip = html('div', 'chart-tip', document.body);
			tip.setAttribute('aria-hidden', 'true');   // the page announces values itself (see announce)
		}
		tip.replaceChildren();
		html('strong', null, tip, value);
		html('span', null, tip, label);
		if (detail) html('span', 'chart-tip-detail', tip, detail);
		tip.hidden = false;

		// Above the mark, centred on it, kept inside the window; below it if there is no room above
		var box = anchor.getBoundingClientRect();
		var width = tip.offsetWidth, height = tip.offsetHeight;
		var left = box.left + box.width / 2 - width / 2;
		left = Math.max(8, Math.min(document.documentElement.clientWidth - width - 8, left));
		var top = box.top - height - 10;
		if (top < 8) top = box.bottom + 10;
		tip.style.left = (left + window.scrollX) + 'px';
		tip.style.top = (top + window.scrollY) + 'px';
	}

	function hideTip() {
		if (tip) tip.hidden = true;
	}

	// Screen readers hear the focused mark through a polite live region next to the chart
	function announce(element, text) {
		var status = element.querySelector('.chart-status');
		if (!status) {
			status = html('p', 'sr-only chart-status', element);
			status.setAttribute('role', 'status');
		}
		status.textContent = text;
	}

	// ---------- Column chart (SVG) ----------

	function columns(element, rows, options) {
		remember(element, columns, rows, options);
		element.replaceChildren();
		if (!rows.length) { showEmpty(element, options.empty); return; }

		var format = options.format || String;
		var axisFormat = options.axisFormat || format;
		var shortLabel = options.shortLabel || function (l) { return l; };
		var longLabel = options.longLabel || function (l) { return l; };

		var width = Math.max(240, element.clientWidth);
		var plotHeight = options.height || 200;
		var top = 22;                 // room for the label above the tallest column
		var axisBand = 26;            // room for the labels under the columns
		var height = top + plotHeight + axisBand;

		var max = 0;
		rows.forEach(function (r) { max = Math.max(max, r.value); });
		var step = niceStep(max > 0 ? max : 1, 4);
		var yMax = Math.max(step, Math.ceil(max / step) * step);

		var root = svg('svg', { width: width, height: height, 'class': 'chart-svg', focusable: 'false' }, element);

		// Measure the widest y-axis label to know where the plot starts
		var probe = svg('text', { 'class': 'chart-axis' }, root);
		probe.textContent = axisFormat(yMax);
		var left = Math.ceil(probe.getBBox().width) + 10;
		root.removeChild(probe);
		var right = 4;
		var plotWidth = width - left - right;
		var base = top + plotHeight;
		function y(value) { return base - value / yMax * plotHeight; }

		// Gridlines and y-axis labels (hairlines, the baseline a step darker)
		var grid = svg('g', { 'class': 'chart-grid' }, root);
		for (var v = 0; v <= yMax + step / 2; v += step) {
			svg('line', { x1: left, x2: width - right, y1: y(v), y2: y(v), 'class': v === 0 ? 'chart-baseline' : '' }, grid);
			var tick = svg('text', { x: left - 8, y: y(v), dy: '0.32em', 'text-anchor': 'end', 'class': 'chart-axis' }, grid);
			tick.textContent = axisFormat(v);
		}

		var slot = plotWidth / rows.length;
		var columnWidth = Math.max(2, Math.min(MAX_COLUMN, slot * 0.62));

		// Label every k-th column so the labels don't run into each other
		var labelWidth = 0;
		var probeLabel = svg('text', { 'class': 'chart-axis' }, root);
		rows.forEach(function (r) {
			probeLabel.textContent = shortLabel(r.label);
			labelWidth = Math.max(labelWidth, probeLabel.getBBox().width);
		});
		root.removeChild(probeLabel);
		var every = Math.max(1, Math.ceil((labelWidth + 12) / slot));

		var marks = svg('g', {}, root);
		var peak = -1;
		rows.forEach(function (r, i) { if (peak < 0 || r.value > rows[peak].value) peak = i; });

		var columnNodes = rows.map(function (r, i) {
			var centre = left + slot * i + slot / 2;
			var x = centre - columnWidth / 2;
			var h = base - y(r.value);
			var node = null;
			if (h > 0) {   // a zero draws nothing
				// Square at the baseline, rounded at the data end
				var radius = Math.min(RADIUS, columnWidth / 2, h);
				var d = 'M' + x + ',' + base
					+ 'V' + (base - h + radius)
					+ 'Q' + x + ',' + (base - h) + ' ' + (x + radius) + ',' + (base - h)
					+ 'H' + (x + columnWidth - radius)
					+ 'Q' + (x + columnWidth) + ',' + (base - h) + ' ' + (x + columnWidth) + ',' + (base - h + radius)
					+ 'V' + base + 'Z';
				node = svg('path', { d: d, 'class': 'chart-mark' }, marks);
			}
			if (i % every === 0) {
				var label = svg('text', { x: centre, y: base + 18, 'text-anchor': 'middle', 'class': 'chart-axis' }, root);
				label.textContent = shortLabel(r.label);
			}
			return node;
		});

		// One direct label: the value on top of the tallest column
		if (rows[peak].value > 0) {
			var peakLabel = svg('text', {
				x: left + slot * peak + slot / 2, y: y(rows[peak].value) - 7,
				'text-anchor': 'middle', 'class': 'chart-value'
			}, root);
			peakLabel.textContent = format(rows[peak].value);
		}

		// Hover: the whole slot (full height) is the target, so a short column is still easy to hit
		var hits = svg('g', {}, root);
		var active = -1;
		var hitNodes = rows.map(function (r, i) {
			var hit = svg('rect', { x: left + slot * i, y: top, width: slot, height: plotHeight, 'class': 'chart-hit' }, hits);
			hit.addEventListener('pointerenter', function () { activate(i); });
			hit.addEventListener('pointerleave', function () { activate(-1); });
			return hit;
		});

		function activate(i) {
			if (active >= 0 && columnNodes[active]) columnNodes[active].classList.remove('is-active');
			active = i;
			if (i < 0) { hideTip(); return; }
			if (columnNodes[i]) columnNodes[i].classList.add('is-active');
			var r = rows[i];
			showTip(columnNodes[i] || hitNodes[i], format(r.value), longLabel(r.label), r.detail);
			announce(element, longLabel(r.label) + ': ' + format(r.value) + (r.detail ? ', ' + r.detail : ''));
		}

		// Keyboard: focus the chart, then the arrow keys step through the columns
		root.setAttribute('tabindex', '0');
		root.setAttribute('role', 'group');
		root.setAttribute('aria-label', (options.label || 'Chart') + '. Use the left and right arrow keys to read each value.');
		root.addEventListener('keydown', function (event) {
			var next = active;
			if (event.key === 'ArrowRight') next = Math.min(rows.length - 1, active + 1);
			else if (event.key === 'ArrowLeft') next = Math.max(0, active < 0 ? 0 : active - 1);
			else if (event.key === 'Home') next = 0;
			else if (event.key === 'End') next = rows.length - 1;
			else if (event.key === 'Escape') next = -1;
			else return;
			event.preventDefault();
			activate(next);
		});
		root.addEventListener('focus', function () { if (active < 0) activate(0); });
		root.addEventListener('blur', function () { activate(-1); });
	}

	// ---------- Ranked horizontal bars (HTML) ----------

	function bars(element, rows, options) {
		remember(element, bars, rows, options);
		element.replaceChildren();
		if (!rows.length) { showEmpty(element, options.empty); return; }

		var format = options.format || String;
		var longLabel = options.longLabel || function (l) { return l; };
		var max = 0;
		rows.forEach(function (r) { max = Math.max(max, r.value); });

		var list = html('ol', 'hbar-list', element);
		rows.forEach(function (r) {
			var item = html('li', 'hbar-row', list);
			item.tabIndex = 0;

			var name;
			if (options.href) {
				name = html('a', 'hbar-label', item, r.label);
				name.href = options.href(r);
				name.tabIndex = -1;   // the row itself takes focus
			} else {
				name = html('span', 'hbar-label', item, r.label);
			}
			name.title = r.label;

			var track = html('span', 'hbar-track', item);
			var fill = html('span', 'hbar-fill', track);
			// A small value still shows a sliver; zero shows nothing
			fill.style.width = r.value > 0 ? Math.max(1, 100 * r.value / max) + '%' : '0';

			html('span', 'hbar-value', item, format(r.value));
			item.setAttribute('aria-label', longLabel(r.label) + ': ' + format(r.value) + (r.detail ? ', ' + r.detail : ''));

			function show() {
				item.classList.add('is-active');
				showTip(fill.offsetWidth ? fill : track, format(r.value), longLabel(r.label), r.detail);
			}
			function hide() {
				item.classList.remove('is-active');
				hideTip();
			}
			item.addEventListener('pointerenter', show);
			item.addEventListener('pointerleave', hide);
			item.addEventListener('focus', show);
			item.addEventListener('blur', hide);
			item.addEventListener('keydown', function (event) {
				if (event.key === 'Enter' && options.href) window.location = options.href(r);
				if (event.key === 'Escape') hide();
			});
		});
	}

	// ---------- Re-draw on resize ----------

	var drawn = [];   // [{element, draw, rows, options}]

	function remember(element, draw, rows, options) {
		for (var i = 0; i < drawn.length; i++) {
			if (drawn[i].element === element) { drawn[i] = { element: element, draw: draw, rows: rows, options: options }; return; }
		}
		drawn.push({ element: element, draw: draw, rows: rows, options: options });
	}

	var resizeTimer = null;
	var lastWidth = document.documentElement.clientWidth;
	window.addEventListener('resize', function () {
		clearTimeout(resizeTimer);
		resizeTimer = setTimeout(function () {
			var width = document.documentElement.clientWidth;
			if (width === lastWidth) return;   // e.g. a mobile address bar hiding: nothing to re-draw
			lastWidth = width;
			hideTip();
			drawn.forEach(function (c) { if (c.draw === columns) c.draw(c.element, c.rows, c.options); });
		}, 150);
	});

	// Draw a chart again at its element's current size (e.g. after it was hidden, when its width read as 0)
	function redraw(element) {
		drawn.forEach(function (c) { if (c.element === element) c.draw(c.element, c.rows, c.options); });
	}

	return { columns: columns, bars: bars, redraw: redraw, hideTip: hideTip };
})();

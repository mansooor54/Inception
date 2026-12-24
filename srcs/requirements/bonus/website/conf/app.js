(() => {
	const root = document.documentElement;
	const toggleBtn = document.getElementById("theme-toggle");
	const filterButtons = document.querySelectorAll(".filter-btn");
	const cards = document.querySelectorAll("#service-grid .card");

	const savedTheme = localStorage.getItem("inception-theme");
	if (savedTheme === "light" || savedTheme === "dark") {
		root.dataset.theme = savedTheme;
	}

	if (toggleBtn) {
		toggleBtn.addEventListener("click", () => {
			const next = root.dataset.theme === "light" ? "dark" : "light";
			root.dataset.theme = next;
			localStorage.setItem("inception-theme", next);
		});
	}

	filterButtons.forEach((btn) => {
		btn.addEventListener("click", () => {
			const filter = btn.dataset.filter;
			filterButtons.forEach((b) => b.classList.toggle("active", b === btn));
			cards.forEach((card) => {
				const show = filter === "all" || card.dataset.category === filter;
				card.hidden = !show;
			});
		});
	});
})();

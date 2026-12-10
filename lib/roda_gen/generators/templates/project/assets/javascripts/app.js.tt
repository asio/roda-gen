(() => {
  const init = () => {
    const country = document.querySelector('select[name="country"]');
    if (!country) return;

    // data-country-iso is set on each <optgroup> by the create-account and profile views
    const syncToCountry = (selectName) => {
      const sel = document.querySelector(`select[name="${selectName}"]`);
      const first = sel
        ?.querySelector(`optgroup[data-country-iso="${country.value}"]`)
        ?.querySelector('option');
      if (first) sel.value = first.value;
    };

    country.addEventListener('change', () => {
      syncToCountry('language');
      syncToCountry('time_zone');
    });
  };

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
})();

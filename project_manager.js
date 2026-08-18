/* Project Manager - Utility untuk manage project di localStorage */

const ProjectManager = (() => {
  const STORAGE_KEY = 'SUDESKA_PROJECTS';

  function getAll() {
    const data = localStorage.getItem(STORAGE_KEY);
    return data ? JSON.parse(data) : {};
  }

  function save(slug, project) {
    const all = getAll();
    all[slug] = {
      ...project,
      tanggalGenerate: new Date().toISOString()
    };
    localStorage.setItem(STORAGE_KEY, JSON.stringify(all));
  }

  function get(slug) {
    const all = getAll();
    return all[slug] || null;
  }

  function delete_(slug) {
    const all = getAll();
    delete all[slug];
    localStorage.setItem(STORAGE_KEY, JSON.stringify(all));
  }

  function list() {
    return Object.entries(getAll()).map(([slug, proj]) => ({
      slug,
      judul: proj.judul || '(tanpa judul)',
      tanggalGenerate: proj.tanggalGenerate,
      ...proj
    }));
  }

  return { getAll, save, get, delete: delete_, list };
})();

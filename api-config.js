// API Configuration
// Google Apps Script Backend Endpoint

const API_ENDPOINT = 'https://script.google.com/macros/s/AKfycbxYJmXGWEJCrjWWTfO0Dh8EIdarOumuQ3wT4ouA1A5Z-T86jwaIUS2FffTBxCnCSWcp/exec';

// API Call Helper
async function callAPI(aksi, params = {}) {
  try {
    const payload = {
      aksi: aksi,
      ...params
    };

    console.log('🔵 API Request:', aksi, params);

    const response = await fetch(API_ENDPOINT, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
      },
      body: JSON.stringify(payload)
    });

    if (!response.ok) {
      throw new Error(`HTTP ${response.status}: ${response.statusText}`);
    }

    const result = await response.json();
    console.log('🟢 API Response:', result);

    return result;
  } catch (error) {
    console.error('🔴 API Error:', error);
    return {
      ok: false,
      message: 'API Error: ' + error.message
    };
  }
}

// Wrapper functions untuk mudah digunakan

async function api_daftarProject(projectData) {
  return callAPI('daftar_project', { p: projectData });
}

async function api_ambilProject(slug, mode = 'full') {
  return callAPI('ambil_project', { p: slug, mode: mode });
}

async function api_listProject() {
  return callAPI('list_project');
}

async function api_simpanHasil(slug, hasilData) {
  return callAPI('simpan_hasil', { p: slug, hasil: hasilData });
}

async function api_ambilHasil(slug) {
  return callAPI('ambil_hasil', { p: slug });
}

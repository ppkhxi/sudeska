// SUDESKA Backend - Google Apps Script
// Deploy sebagai web app untuk handle API requests

const SPREADSHEET_ID = 'YOUR_SPREADSHEET_ID_HERE'; // Will set up later

// Main API handler
function doPost(e) {
  try {
    const data = JSON.parse(e.postData.contents);
    const aksi = data.aksi;

    console.log('API Request:', aksi);

    if (aksi === 'daftar_project') {
      return handleDaftarProject(data);
    } else if (aksi === 'ambil_project') {
      return handleAmbilProject(data);
    } else if (aksi === 'list_project') {
      return handleListProject(data);
    } else if (aksi === 'simpan_hasil') {
      return handleSimpanHasil(data);
    } else if (aksi === 'ambil_hasil') {
      return handleAmbilHasil(data);
    } else {
      return sendResponse(false, 'Aksi tidak dikenali: ' + aksi);
    }
  } catch (error) {
    console.error('Error:', error);
    return sendResponse(false, 'Server error: ' + error.message);
  }
}

// ==================== PROJECT MANAGEMENT ====================

function handleDaftarProject(data) {
  try {
    const p = data.p || {};
    const ss = SpreadsheetApp.openById(SPREADSHEET_ID);

    // Create new sheet untuk project
    const sheetName = 'proj_' + p.slug;
    if (!ss.getSheetByName(sheetName)) {
      ss.insertSheet(sheetName);
    }

    // Save project metadata to "projects" sheet
    const projectsSheet = ss.getSheetByName('projects') || ss.insertSheet('projects', 0);
    const lastRow = projectsSheet.getLastRow();

    projectsSheet.getRange(lastRow + 1, 1, 1, 5).setValues([[
      p.slug,
      p.nama,
      p.pemegang,
      p.zona,
      new Date().toISOString()
    ]]);

    return sendResponse(true, 'Project berhasil didaftar', {
      slug: p.slug,
      nama: p.nama
    });
  } catch (error) {
    return sendResponse(false, 'Gagal daftar project: ' + error.message);
  }
}

function handleAmbilProject(data) {
  try {
    const p = data.p;
    const mode = data.mode || 'full';

    // Cek di localStorage hasil pengiriman
    const properties = PropertiesService.getUserProperties();
    const projectKey = 'project_' + p;
    const projectData = properties.getProperty(projectKey);

    if (!projectData) {
      return sendResponse(false, 'Project tidak ditemukan: ' + p);
    }

    const project = JSON.parse(projectData);

    if (mode === 'petugas') {
      // Untuk petugas, kasih minimal data (no rencana coordinates)
      project.titik = project.titik.map(t => ({
        no_urut: t.no_urut,
        pal: t.pal,
        poligon: t.poligon,
        ket: t.ket,
        x: null, // Hide rencana coordinates
        y: null
      }));
    }

    return sendResponse(true, 'Project ditemukan', {
      project: project
    });
  } catch (error) {
    return sendResponse(false, 'Gagal ambil project: ' + error.message);
  }
}

function handleListProject() {
  try {
    const ss = SpreadsheetApp.openById(SPREADSHEET_ID);
    const projectsSheet = ss.getSheetByName('projects');

    if (!projectsSheet) {
      return sendResponse(true, 'Tidak ada projects', { projects: [] });
    }

    const data = projectsSheet.getDataRange().getValues();
    const projects = data.slice(1).map(row => ({
      slug: row[0],
      nama: row[1],
      pemegang: row[2],
      zona: row[3],
      terdaftar: row[4]
    }));

    return sendResponse(true, 'Projects ditemukan', {
      projects: projects,
      count: projects.length
    });
  } catch (error) {
    return sendResponse(false, 'Gagal list projects: ' + error.message);
  }
}

// ==================== HASIL PENGIRIMAN ====================

function handleSimpanHasil(data) {
  try {
    const p = data.p;
    const hasil = data.hasil;

    // Save ke sheet khusus untuk results
    const ss = SpreadsheetApp.openById(SPREADSHEET_ID);
    const resultsSheet = ss.getSheetByName('hasil') || ss.insertSheet('hasil');

    // Tambah header jika kosong
    if (resultsSheet.getLastRow() === 0) {
      resultsSheet.appendRow([
        'slug', 'no_urut', 'metode', 'x', 'y', 'lat', 'lon', 'akurasi',
        'catatan', 'pelaksana', 'tanggal', 'terima_waktu'
      ]);
    }

    // Append hasil
    resultsSheet.appendRow([
      p,
      hasil.no_urut,
      hasil.metode,
      hasil.x,
      hasil.y,
      hasil.lat || '',
      hasil.lon || '',
      hasil.akurasi || '',
      hasil.catatan || '',
      hasil.pelaksana || '',
      hasil.tanggal || '',
      new Date().toISOString()
    ]);

    // Save ke file lokal juga
    const fileName = 'hasil_' + p + '.json';
    const folder = DriveApp.getRootFolder();

    // Cek apakah file sudah ada
    const files = folder.getFilesByName(fileName);
    let hasilArray = [];

    if (files.hasNext()) {
      const file = files.next();
      hasilArray = JSON.parse(file.getBlob().getDataAsString());
      file.setContent(JSON.stringify([...hasilArray, hasil], null, 2));
    } else {
      const newFile = folder.createFile(fileName, JSON.stringify([hasil], null, 2));
      newFile.setMimeType('application/json');
    }

    return sendResponse(true, 'Hasil berhasil disimpan', {
      no_urut: hasil.no_urut,
      waktu: new Date().toISOString()
    });
  } catch (error) {
    return sendResponse(false, 'Gagal simpan hasil: ' + error.message);
  }
}

function handleAmbilHasil(data) {
  try {
    const p = data.p;
    const fileName = 'hasil_' + p + '.json';
    const folder = DriveApp.getRootFolder();
    const files = folder.getFilesByName(fileName);

    if (!files.hasNext()) {
      return sendResponse(true, 'Belum ada hasil', { hasil: [] });
    }

    const file = files.next();
    const hasilData = JSON.parse(file.getBlob().getDataAsString());

    return sendResponse(true, 'Hasil ditemukan', {
      hasil: hasilData
    });
  } catch (error) {
    return sendResponse(false, 'Gagal ambil hasil: ' + error.message);
  }
}

// ==================== UTILITIES ====================

function sendResponse(ok, message, data = {}) {
  const response = {
    ok: ok,
    message: message,
    ...data
  };

  return ContentService
    .createTextOutput(JSON.stringify(response))
    .setMimeType(ContentService.MimeType.JSON);
}

// Helper: Test API locally
function testAPI() {
  const testData = {
    aksi: 'list_project'
  };

  const response = doPost({
    postData: {
      contents: JSON.stringify(testData)
    }
  });

  console.log('Test result:', response);
}

# SUDESKA - Sistem Ukur Data Episentrum Kawasan Hutan

Aplikasi web untuk pendokumentasian hasil pengukuran data episentrum kawasan hutan dengan fitur:
- Setup project dari data CSV
- Form entry data hasil ukur dengan validasi real-time
- Monitoring dan tracking status pengiriman
- Generate laporan Berita Acara (BA) otomatis

## 📁 Struktur Folder

```
D:\SUDESKA APP\
├── index.html              # Entry point
├── sudeska.html            # Menu utama (Setup, Proses, Recap)
├── setup_project_sudeska.html    # Menu 1 - Setup project
├── proses_sudeska.html     # Menu 2 - Form entry & monitoring
├── form_petugas.html       # Form untuk entry data
├── rekap_ba_sudeska.html   # Menu 3 - Recap & BA generation
├── project_manager.js      # Helper functions
├── netlify.toml            # Netlify configuration
├── lib/                    # Library dependencies
│   ├── docx.umd.min.js     # Word document generation
│   ├── jszip.min.js        # ZIP handling
│   ├── FileSaver.min.js    # File download
│   └── xlsx.full.min.js    # Excel file handling
├── data/                   # Project data (client-side storage)
└── api/                    # Netlify Functions (backend - optional)
```

## 🚀 Deployment ke Netlify

### Option 1: Via GitHub (Recommended)
```bash
# 1. Create GitHub repo
git init
git add .
git commit -m "Initial SUDESKA deployment"
git branch -M main
git remote add origin https://github.com/YOUR_USERNAME/sudeska.git
git push -u origin main

# 2. Connect to Netlify
# - Go to netlify.com → New site from Git
# - Select GitHub repo
# - Deploy (no build command needed)
```

### Option 2: Direct Upload
```bash
# 1. Install Netlify CLI
npm install -g netlify-cli

# 2. Login & Deploy
netlify login
netlify deploy --prod --dir=.
```

## 📋 Features Status

### ✅ Complete
- [x] Menu 1: Project setup dengan CSV import
- [x] Menu 2: Form entry dengan validation real-time
- [x] Data persistence dengan localStorage
- [x] Coordinate validation & distance calculation
- [x] Warning list untuk entry yang perlu perbaikan
- [x] Status tracking (titik terisi, sudah terkirim)
- [x] Responsive UI design

### ⚠️ Minor Issues
- [ ] CSV upload conditional rendering (JavaScript event handler)
- [ ] Date picker formatting (HTML5 input)
- [ ] API backend connectivity (perlu setup server)

## 🔧 Configuration

### API Endpoint
Untuk connect ke backend, edit variable di form_petugas.html:
```javascript
// Change localhost:8766 to production server
const API_URL = 'https://api.sudeska.example.com';
```

### localStorage Keys
- `SUDESKA_PROJECTS` - Daftar projects
- `sudeska_rencana_[slug]` - Project rencana data
- `sudeska_isian_[slug]_[regu]` - Form entry data

## 🔐 Security Notes
- Aplikasi ini menggunakan localStorage (client-side storage)
- Data sensitif tidak boleh disimpan di client
- Implementasikan authentication sebelum production
- Setup CORS headers di backend API

## 📱 Browser Support
- Chrome/Chromium (Latest)
- Firefox (Latest)
- Safari (Latest)
- Edge (Latest)

## 📞 Support
Untuk pertanyaan atau issue, hubungi tim development.

---
**Last Updated**: 2026-08-19
**Version**: 1.0.0

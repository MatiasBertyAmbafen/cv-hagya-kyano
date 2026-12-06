#!/usr/bin/env node
/**
 * server.js — Server statis minimal untuk CV HAGYA KYANO
 * Hanya memakai modul bawaan Node.js (http, fs, path) — TANPA dependensi.
 * Cocok untuk Hostinger Managed Node.js (startup file: server.js) maupun
 * VPS/virtual machine lainnya. Untuk hosting statis (cPanel/Netlify/Vercel),
 * berkas ini tidak diperlukan — cukup unggah index.html.
 *
 * Menjalankan: node server.js   (PORT dapat diatur via environment)
 */
'use strict';

const http = require('http');
const fs = require('fs');
const path = require('path');

const PORT = Number(process.env.PORT || 3000);
const HOST = process.env.HOST || '0.0.0.0';
const ROOT = __dirname;

const MIME = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.svg': 'image/svg+xml',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.webp': 'image/webp',
  '.gif': 'image/gif',
  '.ico': 'image/x-icon',
  '.pdf': 'application/pdf',
  '.mp4': 'video/mp4',
  '.webm': 'video/webm',
  '.woff2': 'font/woff2',
  '.txt': 'text/plain; charset=utf-8',
  '.sql': 'text/plain; charset=utf-8',
  '.md': 'text/plain; charset=utf-8',
};

function send(res, code, headers, body) {
  res.writeHead(code, headers);
  res.end(body);
}

const server = http.createServer((req, res) => {
  try {
    let urlPath = decodeURIComponent((req.url || '/').split('?')[0]);
    // Normalisasi & cegah path traversal
    urlPath = path.normalize(urlPath).replace(/^(\.\.[/\\])+/, '');
    if (urlPath === '/' || urlPath === '\\') urlPath = '/index.html';
    // Blokir berkas tersembunyi & berkas sensitif (.env, .git, dll.)
    if (/(^|\/)\.[^./]/.test(urlPath) || /\.env/i.test(urlPath)) {
      return send(res, 403, { 'Content-Type': 'text/plain' }, 'Forbidden');
    }
    let filePath = path.join(ROOT, urlPath);
    if (!filePath.startsWith(ROOT)) {
      return send(res, 403, { 'Content-Type': 'text/plain' }, 'Forbidden');
    }
    // SPA: rute tanpa ekstensi → index.html
    if (!path.extname(filePath)) filePath = path.join(ROOT, 'index.html');
    fs.stat(filePath, (err, st) => {
      if (err || !st.isFile()) {
        return send(res, 404, { 'Content-Type': 'text/plain; charset=utf-8' }, '404 — Berkas tidak ditemukan');
      }
      const ext = path.extname(filePath).toLowerCase();
      const headers = {
        'Content-Type': MIME[ext] || 'application/octet-stream',
        'X-Content-Type-Options': 'nosniff',
        'X-Frame-Options': 'SAMEORIGIN',
        'Referrer-Policy': 'strict-origin-when-cross-origin',
        'Cache-Control': ext === '.html' ? 'no-cache' : 'public, max-age=86400',
      };
      if (process.env.FORCE_HTTPS === '1') headers['Strict-Transport-Security'] = 'max-age=31536000; includeSubDomains';
      fs.readFile(filePath, (e2, data) => {
        if (e2) return send(res, 500, { 'Content-Type': 'text/plain' }, 'Internal Server Error');
        send(res, 200, headers, data);
      });
    });
  } catch (e) {
    send(res, 500, { 'Content-Type': 'text/plain' }, 'Internal Server Error');
  }
});

server.listen(PORT, HOST, () => {
  console.log('CV HAGYA KYANO — server berjalan di http://' + (HOST === '0.0.0.0' ? 'localhost' : HOST) + ':' + PORT);
});

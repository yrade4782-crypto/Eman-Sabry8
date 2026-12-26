// املأ هذه القيم (الشرح في ملف README)
const CONFIG = {
  SUPABASE_URL: '',            // رابط المشروع
  SUPABASE_KEY: '',            // المفتاح العام anon / publishable فقط
  ADMIN_EMAIL: '',             // إيميل حساب صاحبة المتجر (يُكتب هنا مرة واحدة)
  STORE_NAME: 'Eman Sabry',
  WHATSAPP_NUMBER: '201060103966',         // واتساب صاحبة الموقع بالصيغة 201XXXXXXXXX
  TRANSFER_NUMBER: '01060103966'          // رقم المحفظة أو إنستاباي
};

const db = CONFIG.SUPABASE_URL && window.supabase
  ? window.supabase.createClient(CONFIG.SUPABASE_URL, CONFIG.SUPABASE_KEY)
  : null;

const money = n => Number(n).toLocaleString('ar-EG') + ' ج.م';

function el(tag, text, cls) {
  const n = document.createElement(tag);
  if (text) n.textContent = text;
  if (cls) n.className = cls;
  return n;
}

// مكان الصورة يبقى فارغاً ونظيفاً إذا لم توجد صورة
function media(url, alt) {
  const box = el('div', '', 'media');
  if (url) {
    const img = el('img');
    img.alt = alt;
    img.onerror = () => img.remove();
    img.src = url;
    box.append(img);
  }
  return box;
}

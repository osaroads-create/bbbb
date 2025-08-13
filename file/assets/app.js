// assets/app.js - Simple client-side rendering for static site (Arabic RTL)
const DATA_URL = '/data/articles.json';
let ARTICLES = [];

async function loadData(){
  const res = await fetch(DATA_URL);
  ARTICLES = await res.json();
}
function el(tag, attrs={}, children=[]){
  const e = document.createElement(tag);
  for(const k in attrs){
    if(k==='html'){ e.innerHTML = attrs[k]; continue;}
    e.setAttribute(k, attrs[k]);
  }
  if(typeof children === 'string') e.textContent = children;
  else children.forEach(c => e.appendChild(c));
  return e;
}

function formatDate(d){ return d; }

// Home render
function renderHome(){
  const main = document.getElementById('main');
  main.innerHTML = '';
  const hero = ARTICLES[0];
  const heroCard = el('div', {class:'hero-card'});
  heroCard.appendChild(el('img', {src:hero.image, alt:hero.title}));
  const card = el('div',{class:'card'});
  card.appendChild(el('div',{class:'meta', html: hero.category + ' • ' + hero.date}));
  card.appendChild(el('h2',{class:'article-title', html: hero.title}));
  card.appendChild(el('p', {html: hero.excerpt}));
  heroCard.appendChild(card);
  main.appendChild(heroCard);

  const list = el('div',{class:'card', html:'<h3>أحدث الأخبار</h3>'});
  ARTICLES.slice(1).forEach(a=>{
    const item = el('div',{class:'list-article'});
    const img = el('img',{src:a.image});
    const info = el('div',{},[]);
    info.appendChild(el('div',{class:'meta', html: a.category + ' • ' + a.date}));
    const title = el('a',{href:'/article.html?slug='+a.slug, html: a.title});
    title.className='article-title';
    info.appendChild(title);
    info.appendChild(el('p',{html:a.excerpt}));
    item.appendChild(img);
    item.appendChild(info);
    list.appendChild(item);
  });
  main.appendChild(list);

  // aside widgets
  const aside = document.getElementById('aside');
  if(aside){
    aside.innerHTML='';
    const trending = el('div',{class:'card', html:'<h4>الأكثر قراءة</h4>'});
    ARTICLES.slice(0,5).forEach(a=>{
      const link = el('a',{href:'/article.html?slug='+a.slug, html:a.title});
      trending.appendChild(link);
      trending.appendChild(el('div',{html:'<hr/>'}));
    });
    aside.appendChild(trending);
  }
}

// Article render
function renderArticle(){
  const params = new URLSearchParams(location.search);
  const slug = params.get('slug');
  const a = ARTICLES.find(x=>x.slug===slug) || ARTICLES[0];
  const main = document.getElementById('main');
  main.innerHTML = '';
  const meta = el('div',{class:'meta', html: a.category + ' • ' + a.date + ' • 1234 مشاهدة'});
  const title = el('h1',{class:'article-title', html: a.title});
  const authorBox = el('div',{class:'author-box'});
  authorBox.appendChild(el('div',{class:'author-avatar'}));
  authorBox.appendChild(el('div',{},[el('div',{html:a.author}), el('div',{class:'meta', html:'كاتب'})]));
  const img = el('img',{src:a.image, style:'width:100%;height:300px;object-fit:cover;border-radius:8px;margin-top:8px;'});
  const articleBody = el('div',{class:'article-body', html: a.content});
  main.appendChild(meta);
  main.appendChild(title);
  main.appendChild(authorBox);
  main.appendChild(img);
  main.appendChild(articleBody);

  // comments (localStorage)
  const commentsKey = 'comments_'+a.id;
  const comments = JSON.parse(localStorage.getItem(commentsKey)||'[]');
  const cBox = el('div',{class:'card'});
  cBox.appendChild(el('h3',{html:'التعليقات ('+comments.length+')'}));
  const textarea = el('textarea',{placeholder:'أكتب تعليقك...', style:'width:100%;height:80px;padding:8px;border-radius:6px;border:1px solid #e5e7eb'});
  const btn = el('button',{class:'button', html:'نشر التعليق'});
  btn.onclick = ()=>{
    const text = textarea.value.trim(); if(!text) return alert('اكتب تعليق');
    comments.unshift({text,date:new Date().toISOString()});
    localStorage.setItem(commentsKey, JSON.stringify(comments));
    renderArticle(); // re-render to show comment
  };
  cBox.appendChild(textarea);
  cBox.appendChild(btn);
  comments.forEach(c=>{
    cBox.appendChild(el('div',{html:'<hr/>' + '<div class=\"meta\">'+ (new Date(c.date)).toLocaleString() +'</div><p>'+c.text+'</p>'}));
  });
  main.appendChild(cBox);
}

// Category render
function renderCategory(){
  const params = new URLSearchParams(location.search);
  const cat = params.get('cat') || 'عام';
  const main = document.getElementById('main');
  main.innerHTML = '<h2 class=\"article-title\">قسم: '+cat+'</h2>';
  const list = el('div',{class:'card'});
  ARTICLES.filter(a=>a.category===cat).forEach(a=>{
    const item = el('div',{class:'list-article'});
    item.appendChild(el('img',{src:a.image}));
    const info = el('div',{},[]);
    info.appendChild(el('div',{class:'meta', html: a.date}));
    info.appendChild(el('a',{href:'/article.html?slug='+a.slug, html: a.title, class:'article-title'}));
    info.appendChild(el('p',{html:a.excerpt}));
    item.appendChild(info);
    list.appendChild(item);
  });
  main.appendChild(list);
}

// Search render
function renderSearch(){
  const params = new URLSearchParams(location.search);
  const q = params.get('q') || '';
  const main = document.getElementById('main');
  main.innerHTML = '<h2 class=\"article-title\">نتائج البحث: '+q+'</h2>';
  const list = el('div',{class:'card'});
  ARTICLES.filter(a=>a.title.includes(q) || a.excerpt.includes(q)).forEach(a=>{
    const item = el('div',{class:'list-article'});
    item.appendChild(el('img',{src:a.image}));
    const info = el('div',{},[]);
    info.appendChild(el('a',{href:'/article.html?slug='+a.slug, html: a.title, class:'article-title'}));
    info.appendChild(el('p',{html:a.excerpt}));
    item.appendChild(info);
    list.appendChild(item);
  });
  main.appendChild(list);
}

// Admin simple (localStorage)
function renderAdmin(){
  const main = document.getElementById('main');
  main.innerHTML = '<h2 class=\"article-title\">لوحة تحكم بسيطة</h2>';
  const form = el('div',{class:'admin-form card'});
  form.appendChild(el('input',{id:'title', placeholder:'عنوان المقال'}));
  form.appendChild(el('input',{id:'category', placeholder:'القسم'}));
  form.appendChild(el('input',{id:'author', placeholder:'الكاتب'}));
  form.appendChild(el('textarea',{id:'excerpt', placeholder:'مقتطف صغير'}));
  form.appendChild(el('textarea',{id:'content', placeholder:'المحتوى (HTML مسموح)'}));
  const btn = el('button',{class:'button', html:'إضافة مقال'});
  btn.onclick = ()=>{
    const newA = {
      id: 'x'+Date.now(),
      slug: (document.getElementById('title').value||'untitled').replace(/\s+/g,'-'),
      title: document.getElementById('title').value,
      excerpt: document.getElementById('excerpt').value,
      category: document.getElementById('category').value || 'عام',
      author: document.getElementById('author').value || 'محرر',
      date: new Date().toISOString().slice(0,10),
      image: 'images/placeholder.jpg',
      content: document.getElementById('content').value
    };
    // save to localStorage as draft list
    const drafts = JSON.parse(localStorage.getItem('drafts')||'[]');
    drafts.unshift(newA);
    localStorage.setItem('drafts', JSON.stringify(drafts));
    alert('تم حفظ المسودة محلياً. لعرضها، افتح Console ودعنا ندمجها يدوياً.');
  };
  form.appendChild(btn);
  main.appendChild(form);
}

// Router
async function route(){
  await loadData();
  const path = location.pathname.split('/').pop();
  if(path==='index.html' || path==='' ) renderHome();
  else if(path==='article.html') renderArticle();
  else if(path==='category.html') renderCategory();
  else if(path==='search.html') renderSearch();
  else if(path==='admin.html') renderAdmin();
  else renderHome();
}

// Search box binding
document.addEventListener('DOMContentLoaded', ()=>{
  const sbtn = document.getElementById('searchBtn');
  const sinp = document.getElementById('searchInput');
  if(sbtn){
    sbtn.onclick = ()=>{ location.href = '/search.html?q=' + encodeURIComponent(sinp.value); }
  }
  route();
});
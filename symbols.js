// Symboler för listor, tillfällen och varor. Hämtas ur designprototypen (okdone-design/index.html) med scripts/symx.py.
(()=>{
/* ---------- symboler för listor och tillfällen ----------
   En rad per symbol: namn, ord som ger symbolen, typ av lista (mat, kop eller gora) och delarna.
   s = svart, v = vitt, m = en mörkare ton av listans färg. Rutnätet är 96 och motivet står på underkanten.
   Ny symbol: lägg till en rad. Gissningen tar första raden vars ord passar, så smala ord ska ligga före breda.
   Orden prövas mot ett ord i taget: ^ är ordets början och $ dess slut. */
const SYM={
 gran:{n:'Julgran',o:/jul(?!i|klapp)|advent|lucia|tomte/,t:'mat',d:'m:M41 80h14v16H41z|s:M48 14l20 24H58l18 22H64l18 24H14l18-24H20l18-22H28z|v:M48 2l5 9-5 9-5-9zM42 34h8v8h-8zM54 48h8v8h-8zM32 54h8v8h-8zM44 68h8v8h-8zM64 70h8v8h-8zM24 72h8v8h-8z'},
 skal:{n:'Champagneglas',o:/nyår|bubbel|champagne|skål/,t:'mat',d:'v:M32 14h32v32L53 60H43L32 46z|m:M32 28h32v18L53 60H43L32 46z|s:M45 60h6v28h-6zM28 88h40v8H28z|v:M39 38h6v6h-6zM50 32h6v6h-6zM47 46h5v5h-5z|s:M40 2h6v6h-6zM54 5h6v6h-6zM39 19h6v6h-6zM52 18h5v5h-5z'},
 glas:{n:'Cocktailglas',o:/mingel|drink|vin$|vinprov|afterwork|systembolag/,t:'mat',d:'v:M18 12h60L48 56z|m:M30 29h36L48 56z|s:M45 52h6v36h-6zM28 88h40v8H28zM40 14h7v7h-7zM54 20h6v6h-6zM46 34h5v5h-5z'},
 stang:{n:'Midsommarstång',o:/midsommar/,t:'mat',d:'s:M44 12h8v84h-8zM16 28h64v7H16z|m:M38 48h20v8H38zM38 66h20v8H38zM38 84h20v8H38zM40 6h16v8H40z|v:M14 38h16l6 6v14l-6 6H14l-6-6V44zM17 46v10h10V46zM66 38h16l6 6v14l-6 6H66l-6-6V44zM69 46v10h10V46z'},
 agg:{n:'Påskägg',o:/påsk/,t:'mat',d:'v:M38 12h20l16 26v32L60 96H36L22 70V38z|m:M22 44h52v12H22z|s:M22 62l9-6 9 6 8-6 9 6 9-6 8 6v8l-8-6-9 6-9-6-8 6-9-6-9 6zM31 28h34v5H31z'},
 pumpa:{n:'Pumpa',o:/halloween|pumpa|höst/,t:'mat',d:'s:M42 14h12v18H42z|v:M20 32h56l14 14v32L76 96H20L6 78V46z|m:M26 32h6v64h-6zM64 32h6v64h-6z|s:M24 62l9-14 9 14zM54 62l9-14 9 14zM22 70h52l-8 14h-8v-6H46v6H30z'},
 krafta:{n:'Kräfta',o:/kräft|skaldjur|^räk/,t:'mat',d:'s:M8 6h9v12h5V6h9v18l-7 8 14 14-6 6-18-18-6-12zM88 6h-9v12h-5V6h-9v18l7 8-14 14 6 6 18-18 6-12z|s:M20 54h56v5H20zM22 66h52v5H22z|v:M38 28h20l8 12v22l-6 20H36l-6-20V40z|m:M31 62h34l-2 7H33zM34 74h28l-1 7H36z|s:M40 36h6v6h-6zM50 36h6v6h-6zM30 82h36l6 14H24z'},
 student:{n:'Studentmössa',o:/student|examen/,t:'mat',d:'v:M8 52l18-20h44l18 20v14H8z|m:M70 32l18 20v14H74V50zM12 80h72v2l-10 14H22L12 82z|s:M14 66h68v14H14zM40 46h16v14H40z'},
 tarta:{n:'Tårta',o:/födelsedag|barnkalas|årskalas|dop(et)?$|namnsdag|tårta|jubileum/,t:'kop',d:'v:M10 48h76v24H10z|m:M10 48h76v10h-8v8h-12v-8H54v12H42V58H28v6H18v-6h-8z|s:M10 72h76v24H10zM28 26h7v22h-7zM45 26h7v22h-7zM62 26h7v22h-7z|v:M31.500 8l6 9-6 7-6-7zM48.500 8l6 9-6 7-6-7zM65.500 8l6 9-6 7-6-7z'},
 tuta:{n:'Festtuta',o:/fest|kalas|party|konfetti/,t:'mat',d:'v:M4 96l26-62 36 36z|s:M14 73l9-22 26 26-22 9zM60 18h9v-9h9v18H69v9H60zM76 44h16v8H84v8H76z|m:M30 34l8-6 34 34-6 8zM42 4h9v9h-9zM84 26h8v8h-8zM78 72h9v9h-9z|v:M24 10l7 7-7 7-7-7zM54 30h8v8h-8zM86 4h7v7h-7zM66 44l6 6-6 6-6-6z'},
 hjarta:{n:'Hjärta',o:/bröllop|förlov|hjärt|dejt|kärlek/,t:'kop',d:'v:M14 18h20l14 14 14-14h20l12 14v20L48 96 2 52V32z|m:M82 18l12 14v20L48 96V82l32-32V30l-8-12z|s:M18 34h12v8H18z'},
 grill:{n:'Grill',o:/grill|bbq/,t:'mat',d:'m:M28 4h7v16h-7zM60 4h7v16h-7zM44 10h7v12h-7z|v:M18 26h26v9H18zM52 26h26v9H52z|s:M8 38h80v8H8zM14 48h68L70 72H26zM30 72h8l-8 24h-8zM58 72h8l8 24h-8z|m:M26 54h44v5H26z'},
 fika:{n:'Fika',o:/fika|kaffe|frukost|brunch|kafferep/,t:'mat',d:'m:M28 6h7v18h-7zM46 6h7v18h-7z|v:M12 32h56v40l-8 10H20l-8-10z|s:M68 38h20v26H68v-8h12V46H68zM4 86h74v10H4z|m:M56 32h12v40l-8 10h-8l4-10z'},
 mys:{n:'Popcorn',o:/mys|film|^bio|snacks|godis/,t:'mat',d:'m:M18 20h10V8h14v6h12V6h14v12h10v18H18z|v:M14 34h68L72 96H24z|s:M28 34h12l3 62H33zM56 34h12l-5 62H53z'},
 roller:{n:'Målarroller',o:/måla|renover|tapet|färg|^hall(en)?$|badrum|vardagsrum|sovrum|kök/,t:'kop',d:'v:M10 34h58v40H10z|m:M22 74h12v10H22zM48 74h10v16H48z|s:M8 12h62v24H8zM70 21h16.500v32H57v-6h23V27H70zM54 48h12v48H54z'},
 hammare:{n:'Hammare',o:/bygg|snick|altan|verktyg|laga|repar|fixa|järnhandel/,t:'kop',d:'v:M40 36h16v60H40z|m:M40 66h16v30H40z|s:M14 14h50l18 14v10H70l-8-4v4H30v-4H14z'},
 soffa:{n:'Soffa',o:/möbl|inred|ikea|soffa/,t:'kop',d:'v:M18 28h60v36H18z|m:M46 28h4v36h-4zM18 56h60v10H18z|s:M6 46h14v20h56V46h14v40H6zM12 86h10v10H12zM74 86h10v10H74z'},
 flytt:{n:'Flyttkartong',o:/flytt|förråd|magasin|loppis|rensa/,t:'gora',d:'m:M12 30l12-16h48l12 16z|v:M10 30h76v66H10z|s:M42 14h12v34H42zM22 74h20v5H22zM22 83h14v5H22z|m:M74 30h12v66H74z'},
 hink:{n:'Hink och mopp',o:/städ|tvätt|diska|hushåll/,t:'gora',d:'s:M68 2h8v64h-8zM12 44h56v8H12z|v:M14 52h52l-7 44H21z|m:M16 64h48l-2 10H18zM58 66h28v12H58z|s:M58 78h6v18h-6zM69 78h6v18h-6zM80 78h6v18h-6zM18 36h6v8h-6zM18 30h38v6H18zM50 36h6v8h-6z'},
 blomma:{n:'Blomma',o:/trädgård|odla|plant|blom|växt|kolonilott/,t:'kop',d:'s:M45 40h7v32h-7z|m:M52 58l16-10v10L52 70zM45 54L29 46v10l16 10z|v:M38 6h20v12h12v18H58v10H38V36H26V18h12z|s:M42 20h12v12H42z|s:M24 70h48v8H24zM28 78h40l-5 18H33z'},
 stuga:{n:'Stuga',o:/stug|torp|landet|sommarhus|hemma|huset/,t:'kop',d:'s:M66 12h12v26H66z|v:M16 46h64v50H16z|s:M48 10L92 50H4z|m:M26 60h16v16H26z|s:M54 60h16v36H54z'},
 talt:{n:'Tält',o:/tält|camping|vandr|scout|fjäll/,t:'kop',d:'v:M48 20l44 76H4z|m:M48 20l44 76H72z|s:M44 8h8v18h-8zM48 48l22 48H26z'},
 bat:{n:'Segelbåt',o:/båt|segl|skärgård|fiske/,t:'kop',d:'s:M46 6h6v66h-6z|v:M42 12v52H10z|m:M56 24v40h26z|s:M4 72h88L76 96H20z|v:M20 78h56v5H20z'},
 parasoll:{n:'Parasoll',o:/strand|^sol|sommar|pool|^bad(a|et)?$/,t:'kop',d:'s:M45 40h7v48h-7z|v:M48 10l42 34H6z|m:M48 10l14 34H34z|s:M46 4h6v8h-6z|m:M10 86h76v10H10z'},
 snogubbe:{n:'Snögubbe',o:/skid|vinter|snö|sportlov|pulka/,t:'kop',d:'s:M34 4h28v16H34zM26 18h44v7H26z|v:M34 25h28l6 8v14l-6 8H34l-6-8V33zM28 54h40l12 14v18L70 96H26L16 86V68z|s:M38 34h6v6h-6zM52 34h6v6h-6zM45 66h6v6h-6zM45 80h6v6h-6z|m:M28 50h40v8H28zM58 58h10v16H58z'},
 vaska:{n:'Resväska',o:/pack|väska|weekend|^helg/,t:'kop',d:'s:M32 12h32v18h-7V19H39v11h-7z|v:M8 30h80v60H8z|m:M76 30h12v60H76z|s:M24 30h9v60h-9zM60 30h9v60h-9zM14 90h12v6H14zM68 90h12v6H68z'},
 flyg:{n:'Flygplan',o:/flyg|^res[ae]|[^p]resan?$|semest|utlands|charter/,t:'kop',d:'s:M40 34v22L4 72V58zM56 34v22l36 16V58zM40 74L22 88v8l18-6zM56 74l18 14v8l-18-6z|v:M40 14l8-12 8 12v72l-8 8-8-8z|m:M50 5l6 9v72l-6 6zM18 42h9v18h-9zM69 42h9v18h-9z|s:M43 16h10v6H43z'},
 bil:{n:'Bil',o:/^bil(en)?$|bilbesikt|däck|verkstad|roadtrip/,t:'kop',d:'v:M22 26h42l16 24h12v30H4V50h8z|m:M28 33h14v17H20zM48 33h13l11 17H48z|s:M4 66h88v14H4zM14 72h20v24H14zM62 72h20v24H62z|v:M20 80h8v8h-8zM68 80h8v8h-8z'},
 hund:{n:'Hund',o:/^hund(?!ra)|valp/,t:'kop',d:'v:M24 20h48l6 14v38L64 94H32L18 72V34z|s:M8 16h20v40H16L8 44zM88 16H68v40h12l8-12z|m:M34 58h28v24l-6 8H40l-6-8z|s:M34 42h8v8h-8zM54 42h8v8h-8zM40 58h16v10H40z'},
 katt:{n:'Katt',o:/^katt|kisse|djur|veterinär/,t:'kop',d:'s:M12 12l22 16h28l22-16v58L66 94H30L12 70z|v:M26 46h16v12H26zM54 46h16v12H54zM42 68h12v7H42z|s:M32 46h5v12h-5zM59 46h5v12h-5z|m:M18 24l12 9-12 9zM78 24l-12 9 12 9z'},
 nalle:{n:'Nalle',o:/barn|bebis|baby|förskola|dagis|leksak/,t:'kop',d:'v:M10 12h22v10h32V12h22v24h-6v40L66 94H30L16 76V36h-6z|m:M16 18h12v12H16zM68 18h12v12H68zM34 60h28v22H34z|s:M32 42h8v9h-8zM56 42h8v9h-8zM42 60h12v8H42z'},
 bok:{n:'Skolbok',o:/skol|plugg|^kurs|^böcker|bokklubb|bibliotek|läx/,t:'kop',d:'v:M16 14h64v70H16z|m:M34 30h34v10H34zM34 46h22v7H34z|s:M16 14h10v82H16zM26 84h54v12H26z|v:M26 87h50v5H26z|s:M60 8h10v22l-5-5-5 5z'},
 apotek:{n:'Första hjälpen',o:/apotek|medicin|hälsa|läkare|sjuk/,t:'kop',d:'s:M32 14h32v18h-7V21H39v11h-7z|v:M8 30h80v66H8z|m:M42 42h13v14h14v13H55v14H42V69H28V56h14z|s:M8 30h80v6H8z'},
 hantel:{n:'Hantel',o:/träning|gym|sport|^löp|match|fotboll/,t:'kop',d:'v:M18 60h60v14H18z|s:M14 38h16v58H14zM66 38h16v58H66z|m:M4 50h10v34H4zM82 50h10v34H82z|v:M18 44h5v22h-5zM70 44h5v22h-5z'},
 troja:{n:'Tröja',o:/kläd|garderob|^skor$|shopping/,t:'kop',d:'v:M32 12h32l28 18-10 20-12-6v52H26V44l-12 6L4 30z|s:M36 12h24l-6 12H42zM26 62h44v10H26z|m:M4 30l10 20 12-6V28zM92 30L82 50l-12-6V28z'},
 paket:{n:'Paket',o:/present|paket|klapp|gåv|önske/,t:'kop',d:'s:M48 28L20 8v20zM48 28L76 8v20z|v:M12 28h72v18H12zM18 46h60v50H18z|m:M18 46h60v6H18z|s:M40 28h16v68H40z'},
 lapp:{n:'Checklista',o:/^göra|todo|ihåg|ärende|jobb|kontor/,t:'gora',d:'v:M16 14h64v82H16z|s:M34 6h28v16H34zM24 34l5-5 5 5 9-9 5 5-14 14zM24 56l5-5 5 5 9-9 5 5-14 14z|m:M54 33h18v7H54zM54 55h18v7H54zM26 76h12v10H26zM54 77h18v7H54z'},
 smiley:{n:'Smiley',o:/smiley/,t:'mat',d:'v:M30 6h36l24 24v42L66 96H30L6 72V30z|m:M66 6l24 24v42L66 96H54l24-28V34L54 6z|s:M28 32h11v16H28zM53 32h11v16H53zM22 58h10v8h28v-8h10v11l-9 10H31l-9-10z'},
 gryta:{n:'Gryta',o:/middag|matlåd|meny|soppa|lunch|gäster|taco/,t:'mat',d:'s:M42 12h12v8H42zM12 20h72v10H12z|v:M18 32h60v64H18z|s:M4 44h14v10H4zM78 44h14v10H78z|m:M18 62h60v10H18z'},
 kasse:{n:'Matkasse',o:/handl|^mat|^ica|coop|willys|hemköp|lidl/,t:'mat',d:'s:M30 8h10v40H30z|m:M44 14l12-8 14 10v32H44z|s:M74 22h8v26h-8z|v:M20 40h52v56H20z|s:M72 40h14v56H72z|m:M34 48h24v8H34z'},
};
const delar=d=>d.split('|').map(p=>`<path class="${p[0]}" d="${p.slice(2)}"/>`).join('');
const sym=n=>`<svg class="sym" width="96" height="96" viewBox="0 0 96 96" aria-hidden="true">${delar((SYM[n]||SYM.kasse).d)}</svg>`;
/* Namn till symbol. null när inget ord passar. */
const gissa=t=>{const o=t.toLowerCase().split(/[^a-zåäöéü0-9]+/).filter(Boolean);return Object.keys(SYM).find(x=>o.some(w=>SYM[x].o.test(w)))||null};
const P={form:'M4 4h7v7H4zM17 13l4 7h-8zM14 4h6v6h-6zM4 14h6v6H4z',stj:'M12 3l2.500 6.500L21 10l-5 4.500L17.500 21 12 17.500 6.500 21 8 14.500 3 10l6.500-.5z',plus:'M12 4v16M4 12h16',x:'M6 6l12 12M18 6L6 18',ner:'M5 9l7 7 7-7',bak:'M15 5l-7 7 7 7',mer:'M5 12h.01M12 12h.01M19 12h.01',lista:'M4 6h1M9 6h11M4 12h1M9 12h11M4 18h1M9 18h11',mat:'M7 3v18M4 3v6h6V3M17 21V3l-3 3v8h3',penna:'M4 20l1-5L16 4l4 4L9 19z',dela:'M12 15V4M8 7l4-4 4 4M5 12v8h14v-8',arkiv:'M4 5h16v4H4zM6 9v11h12V9M10 13h4',in:'M12 4v11M8 12l4 4 4-4M5 20h14',minus:'M4 12h16',ok:'M4 12.500l5 5L20 6',sop:'M5 7h14M10 7V4h4v3M7 7l1 13h8l1-13'};
const ic=n=>`<svg class="i" viewBox="0 0 24 24" aria-hidden="true"><path d="${P[n]}"/></svg>`;

/* ---------- matvarusymboler: 48-rutnät, raka kanter, skuggsida till höger.
   Varje del är färg:väg. Färgen är en hexfärg, eller s = appens svarta, v = bakgrunden, d = skugga, e = dager.
   Huvudfärgen ska vara varans egen färg, formen skiljer varor med samma färg åt. ---------- */
const TON={s:'var(--ink)',v:'var(--bg)',d:'#14141438',e:'#ffffff70'};
/* förpackningar som återkommer i flera färger */
const kartong=(c,l,m)=>`${c}:M9 18l6-10h17l7 10v27H9z|${l}:M15 3h17v6H15z|fff:M12 23h15v16H12z|${m||l}:M12 31h15v8H12z|d:M30 18l2-10 7 10v27h-9z`;
const flaska=(c,l,k)=>`${c}:M20 9h8v9l6 6v22H14V24l6-6z|${k||'s'}:M19 2h10v8H19z|${l}:M14 28h20v11H14z|d:M28 18l6 6v22h-6z`;
const burk=(c,l,m)=>`${c}:M10 10h28v32H10z|s:M7 4h34v7H7zM7 39h34v6H7z|${l}:M14 17h16v16H14z|${m}:M18 21h8v8h-8z|d:M33 11h5v28h-5z`;
const pase=(c,t,i)=>`${c}:M8 10h32v35H8z|${t}:M8 3h32v8H8z|fff:M13 17h20v21H13z|${i}|d:M35 3h5v42h-5z`;
const lokform=c=>`${c}:M20 13h8l15 14v7l-11 9H16L5 34v-7z|7a9a3c:M20 3h3v7h2V3h3v11h-8z|d:M22 14h4v29h-4zM28 13l15 14v7l-11 9h-3l6-10v-6z|e:M14 22h4v13h-4z`;
const citrus=(c,b)=>`${c}:M2 26l6-5 7-9h18l7 9 6 5-6 5-7 9H15l-7-9z|${b}:M25 12l5-9h11l-5 9z|d:M33 12l7 9 6 5-6 5-7 9h-7l7-10v-8l-5-10z`;
const kula=(c)=>`${c}:M15 10h18l11 11v13L33 45H15L4 34V21z`;
const SKUGG='d:M33 10l11 11v13L33 45h-8l11-13V21l-6-11z';
const fileform=(c,r)=>`${c}:M3 30l8-14 20-8h9l5 7v11l-9 12-16 4H8z|${r}:M14 18l4-2 6 24h-5zM24 13l4-2 7 23-4 3zM33 9l4-1 7 17-3 5z`;
const MAT={
 brod:['Bröd','b06f36:M4 20l7-9h26l7 9v19H4z|ecc27e:M13 15h5l-4 12H9zM24 15h5l-4 12h-5zM35 15h5l-4 12h-5z|d:M4 32h40v7H4z'],
 knacke:['Knäckebröd','c9935a:M6 6h36v36H6z|8d5a2b:M11 11h5v5h-5zM21.500 11h5v5h-5zM32 11h5v5h-5zM11 32h5v5h-5zM21.500 32h5v5h-5zM32 32h5v5h-5zM11 21.500h5v5h-5zM32 21.500h5v5h-5z|v:M20 20h8v8h-8z|d:M38 6h4v36H6v-4h32z'],
 bulle:['Bullar','c57f3a:M4 28l6-14 10-6h10l9 6 6 14v10l-6 6H10l-6-6z|8a4f22:M12 30V20l6-5h12l6 6v11l-5 4H20v-5h9v-7l-2-3h-6l-3 3v6z|fff:M9 15h5v4H9zM34 13h5v4h-5zM22 9h5v4h-5zM8 34h5v4H8zM35 37h5v4h-5z|d:M4 36l6 3h29l6-3v2l-6 6H10l-6-6z'],
 potatis:['Potatis','d8ad62:M13 8h16l13 11v14l-9 8H15L5 31V18z|8d6630:M16 17h4v4h-4zM29 21h4v4h-4zM19 30h4v4h-4z|d:M29 8l13 11v14l-9 8h-9l10-9V20z'],
 sotpotatis:['Sötpotatis','c8623a:M3 25l10-11 18-5 14 12-4 12-14 8H14z|e98a5a:M12 22l8-4h6l-9 7zM30 16h6v4h-6z|d:M45 21l-4 12-14 8H14L8 33l20 1 9-8V14z'],
 lok:['Gul lök',lokform('d9962f')],
 rodlok:['Rödlök',lokform('8a2f6b')],
 vitlok:['Vitlök','efe3cf:M20 13h8l14 15v6l-10 9H16L6 34v-6z|c9b18f:M20 2h7v12h-7z|a878a0:M22 14h4v29h-4zM13 24l3-3v19l-3-3zM35 24l-3-3v19l3-3z|d:M28 13l14 15v6l-10 9h-4l7-10v-5z'],
 purjo:['Purjolök','4d8f3c:M17 22L6 3h9l6 9V2h6v10l6-9h9L31 22z|a9cf6f:M17 20h14v11H17z|e9efd0:M17 31h14v11H17z|b59a6a:M17 42h14v4H17z|d:M27 2v10l6-9h9L31 22v24h-5V2z'],
 sparris:['Sparris','9cc84e:M8 14l4-9 4 9v31H8zM20 10l4-8 4 8v35h-8zM32 14l4-9 4 9v31h-8z|5f9331:M8 14l4-9 4 9-4 5zM20 10l4-8 4 8-4 5zM32 14l4-9 4 9-4 5zM8 40h4v-5zM20 37h4v-5zM32 41h4v-5z|3e6fd0:M6 24h36v6H6z|d:M13 19l3-5v31h-3zM25 15l3-5v35h-3zM37 19l3-5v31h-3z'],
 ort:['Dill och örter','3f8f3a:M22 4h5v42h-5zM22 17L10 6v8l12 11zM27 17L39 6v8L27 25zM22 30L6 17v9l16 13zM27 30l16-13v9L27 39z|d:M27 17L39 6v8L27 25zM27 30l16-13v9L27 39z'],
 citron:['Citron',citrus('ffd92e','5a9a3f')],
 lime:['Lime',citrus('8cc63e','3f7a32')],
 apelsin:['Apelsin',kula('f58a1f')+'|4c8f3a:M24 10l4-8h11l-4 8z|ffb45e:M12 22h4v4h-4zM18 32h4v4h-4zM21 18h4v4h-4z|'+SKUGG],
 banan:['Banan','ffd430:M9 5h7l3 13 10 9 15 3v7l-9 6H24L11 33 7 17z|6b4a1f:M8 3h9v6H8zM40 29h5v9h-5z|d:M7 17l6 9 12 9 15 2-5 6H24L11 33z'],
 apple:['Äpple','d63a32:M10 15h9l5 4 5-4h9l5 8-3 13-8 8H16l-8-8-3-13z|6b4a1f:M22 5h4v14h-4z|63a83f:M26 11l5-7h10l-5 7z|e:M11 21h5v8h-5z|d:M29 15h9l5 8-3 13-8 8h-6l8-10V22z'],
 paron:['Päron','c3d14a:M20 11h9l4 10 8 9v8l-7 7H14l-7-7v-8l8-9z|6b4a1f:M23 2h4v10h-4z|5a9a3f:M27 8l4-6h9l-4 6z|d:M29 11l4 10 8 9v8l-7 7h-8l8-10-1-7-7-9z'],
 druvor:['Vindruvor','7b3f8f:M7 13h10v9H7zM19 13h10v9H19zM31 13h10v9H31zM13 24h10v9H13zM25 24h10v9H25zM19 35h10v9H19z|5a9a3f:M22 2h4v9h-4zM26 4h12l-4 7h-8z|e:M9 15h3v3H9zM21 15h3v3h-3zM33 15h3v3h-3zM15 26h3v3h-3zM27 26h3v3h-3zM21 37h3v3h-3z'],
 tomat:['Tomat','e03c2c:M14 13h20l10 10v11L34 44H14L4 34V23z|4c9a3c:M21 4h6v6h9l5 9-9-2-8 7-8-7-9 2 5-9h9z|d:M44 23v11L34 44h-9l11-12V20z'],
 paprika:['Paprika','e2482b:M8 14h11l5 4 5-4h11l5 9-5 16-7 6-9-3-9 3-7-6L3 23z|3f8a37:M21 18l-3-6h4l3-9h6l-3 9h3l-3 6z|e:M10 20h5v12h-5z|d:M22 20h4v21h-4zM40 14l5 9-5 16-7 6-2-1 6-10V21z'],
 gurka:['Gurka','3f8f3a:M5 33L33 5h10v10L15 43H5z|b9df83:M5 33l10 10H5z|8fc65a:M17 26l3-3 3 3-3 3zM26 17l3-3 3 3-3 3zM34 10l3-3 3 3-3 3z|d:M43 5v10L15 43l-3-3z'],
 morot:['Morot','f07a1e:M18 15l15 15L4 44z|4c9a3c:M24 21l1-18h7v9l5-5 5 5-5 5h8v7z|b9520f:M14 24l6 6-2 2-6-6zM21 21l4 4-2 2-4-4z|d:M33 30L4 44l21-21z'],
 sallad:['Sallad','8cc63e:M10 8h9l5-4 5 4h9l5 12-5 16-9 8H19l-9-8L5 20z|e6f3c0:M22 14h4v26h-4zM22 26l-8-8h5l5 5 5-5h5l-8 8z|d:M29 8h9l5 12-5 16-9 8h-3l8-14V18z'],
 broccoli:['Broccoli','2f7d3b:M4 16l6-9 9-2 5-3 6 3 9 3 6 9-3 9-9 3H15l-9-3z|a5cc6b:M17 28h15l-3 17h-9z|59a653:M10 12h6v5h-6zM22 7h6v5h-6zM32 13h6v5h-6zM18 19h6v5h-6z|d:M39 8l6 9-3 9-9 3 3 0-4-1zM27 28h5l-3 17h-4z'],
 avokado:['Avokado','2f5a2c:M20 3h9l6 14 6 10v9l-9 10H16L7 36v-9l7-10z|c9dc7a:M21 9h6l5 11 4 8v7l-6 6H18l-6-6v-7l5-8z|7a4a24:M19 24h10l3 4v5l-3 3H19l-3-3v-5z|e:M20 26h4v3h-4z'],
 svamp:['Svamp','c79b6d:M3 24l6-13 9-6h12l9 6 6 13v5H3z|f0e2c8:M17 29h14l3 15H14z|e9cfa9:M12 14h6v5h-6zM25 10h6v5h-6zM33 18h6v5h-6z|d:M39 11l6 13v5H33l2-6zM26 29h5l3 15h-7z'],
 ingefara:['Ingefära','d3a45c:M4 22l10-6 6 4 4-14h9l1 13 10 4v11l-12 4-3 8h-9l-3-9-12-3z|a87a38:M12 22h3v8h-3zM26 13h7v3h-7zM33 26h3v8h-3zM19 28h3v6h-3z|d:M34 19l10 4v11l-12 4-3 8h-5l2-12 8-6z'],
 majs:['Majs','ffcf33:M17 8l7-6 7 6 3 20-5 14H19l-5-14z|d99a12:M23 6h2v34h-2zM17 13h14v2H17zM16 20h16v2H16zM16 27h16v2H16z|5a9a3f:M14 20L5 14l3 20 11 11h10l11-11 3-20-9 6-1 14-9 8-9-8z|d:M43 14l-9 6-1 14-9 8v3h5l11-11z'],
 artor:['Ärtor','5fa83f:M2 26L15 12l18-2 13 5-4 14-14 9H13z|b7de72:M10 25l5-5h5l2 4-3 6h-6zM21 22l4-5h6l2 4-3 6h-6zM33 18l4-3h4l0 5-3 4h-4z|3b7d33:M2 26l11 12h15l14-9-13 4H15z'],
 bar:['Hallon','d63a6e:M11 14h8v8h-8zM20 14h8v8h-8zM29 14h8v8h-8zM11 23h8v8h-8zM20 23h8v8h-8zM29 23h8v8h-8zM15.500 32h8v8h-8zM24.500 32h8v8h-8z|4c9a3c:M22 3h5v5h8l-3 5H16l-3-5h9z|d:M29 14h8v17h-8zM24.500 32h8v8h-8z'],
 blabar:['Blåbär','3d55a8:M5 22h9l5 5v9l-5 5H5l-4-5v-9zM29 22h9l6 5v9l-6 5h-9l-5-5v-9zM18 6h10l5 5v9l-5 4H18l-5-4v-9z|1f2f6b:M20 9h6v5h-6zM6 26h6v5H6zM31 26h6v5h-6z|d:M28 6l5 5v9l-5 4h-3V6zM38 22l6 5v9l-6 5h-3V22z'],
 jordgubb:['Jordgubbar','e0303a:M8 14h32l4 8-6 13-14 11L10 35 4 22z|4c9a3c:M21 2h6v6h10l4 8-10-2-7 6-7-6-10 2 4-8h10z|ffe08a:M13 22h3v4h-3zM23 25h3v4h-3zM33 22h3v4h-3zM18 32h3v4h-3zM28 32h3v4h-3z|d:M40 14l4 8-6 13-14 11 10-14 3-14z'],
 lax:['Lax',fileform('f58560','ffc4a6')+'|9aa3ad:M8 42l28-4 9-12v5l-8 12-28 3z'],
 fisk:['Fisk','8fb3cc:M3 25l12-13h14l9 9 8-9v26l-8-9-9 9H15z|dce9f0:M9 30h22l-4 4H16l-1 4z|2a3f52:M12 20h4v4h-4zM22 13h3v24h-3z|d:M3 25h43v13l-8-9-9 9H15z'],
 rakor:['Räkor','f79a83:M12 8h18l12 12v10L32 42H18v-9h10l5-6v-4l-6-6H12z|d9573f:M20 8h3v9h-3zM31 9l-5 9 2 2 6-8zM42 24H33v3h9zM30 32l5 6 2-2-5-6z|s:M12 11h4v4h-4z|e2694f:M18 33v9l-9 4v-7l4-2-4-2v-6z'],
 kott:['Kött','c9343a:M9 9h22l12 12v13l-9 7H18L5 28V15z|f6cfc4:M9 9h22l12 12v4L30 13H10l-5 6v-4zM18 21h7l8 9-3 2-7-7h-5z|d:M43 21v13l-9 7H18l-3-3h17l7-5V17z'],
 fars:['Färs','c23b35:M6 30l5-14 9-8h9l10 8 4 14v6H6z|f08d7f:M14 17l7-5 2 3-7 5zM25 11l8 5-2 3-8-5zM11 25l8-4 2 3-8 4zM23 19l9 4-1 3-9-4zM34 21l5 6-2 3-6-6zM20 27l9 3-1 3-9-3z|e8edf0:M2 32h44l-5 13H7z|b9c1c8:M2 32h44l-1 4H3z|d:M39 32h7l-5 13h-7z'],
 bacon:['Bacon','c23a35:M5 6h9l4 9-4 9 4 9-4 10H5l4-10-4-9 4-9zM29 6h9l5 9-5 9 5 9-5 10h-9l5-10-5-9 5-9z|f7c9b8:M14 6h6l4 9-4 9 4 9-4 10h-6l4-10-4-9 4-9z|e58a78:M38 6h4l5 9-5 9 5 9-5 10h-4l5-10-5-9 5-9z'],
 skinka:['Skinka','e98f8f:M6 16l10-10h16l12 12v14L32 43H17L6 32z|fbe3d8:M6 16l10-10h16l12 12v5L30 11H18L9 20v14l-3-2zM22 21h7v7h-7z|d:M44 18v14L32 43H17l-4-4h17l9-9V17z'],
 kyckling:['Kyckling','d68a36:M22 4h14l9 9v13L34 36H22l-7-7V15z|f3e3cc:M16 27l6 6-9 9v4H7v-5H2v-6h4z|f3b35e:M22 10h8v5h-8zM20 17h4v5h-4z|d:M36 4l9 9v13L34 36H22l-3-3h11l9-10V7zM19 30l3 3-9 9v4h-3v-6z'],
 korv:['Korv','7a2f1f:M2 38h8v8H2zM38 2h8v8h-8z|c94f38:M5 31L31 5h7l5 5v7L17 43h-7l-5-5z|f2a08a:M12 29L29 12l3 3-17 17z|d:M43 10v7L17 43h-7l-3-3z'],
 mjolk:['Mjölk',kartong('d3e5f8','2f6fd6','2f6fd6').replace('fff:M12 23','8ec3ff:M12 23')],
 havre:['Havredryck',kartong('dcc79c','6f7f8c','c08a3a')],
 gradde:['Grädde',kartong('f6ead2','d8402f','d8402f')],
 bagare:['Crème fraiche','ecdfc6:M8 16h32l-4 29H12z|3f9a63:M5 8h38v8H5z|3f9a63:M11 27h26l-1 8H12z|d:M36 16h4l-4 29h-4z'],
 yoghurt:['Yoghurt','ecdfc6:M8 16h32l-4 29H12z|cfd6dc:M5 9h38v7H5z|7a5bb5:M11 22h26l-2 17H13z|fff:M19 26h9v9h-9z|d:M36 16h4l-4 29h-4z'],
 agg:['Ägg','f3d9b8:M18 4h12l8 14v14H10V18z|3b82c4:M7 28h34l-7 11h-5v6H19v-6h-5z|fff:M10 28h28l-2 3H12z|d:M30 4l8 14v10h-7V17l-5-13zM35 28h6l-7 11h-5z'],
 smor:['Smör','ffdf6b:M3 22l10-9h32v18l-10 10H3z|fff3bd:M3 22l10-9h32l-10 9z|e9b93a:M3 28h32v3H3z|d:M35 22l10-9v18L35 41z'],
 ost:['Ost','ffc52e:M3 26l31-17 11 9v24H3z|c98a12:M9 31h7v6H9zM23 25h6v6h-6zM33 33h7v6h-7z|ffe183:M3 26l31-17 11 9v8z'],
 vitost:['Fetaost och mozzarella','f4efe4:M4 18l9-8h31v20l-9 9H4z|8fb9f2:M4 24h31v8H4z|d:M35 18l9-8v20l-9 9zM4 18l9-8h31l-9 8z'],
 tomatburk:['Krossade tomater','d8362a:M10 10h28v32H10z|b9c1c8:M7 4h34v7H7zM7 39h34v6H7z|f6e7cf:M12 16h20v18H12z|e03c2c:M17 21h10l3 3v5l-3 3H17l-3-3v-5z|4c9a3c:M20 17h4v5h-4z|d:M33 11h5v28h-5z'],
 konserv:['Bönor','c9b48a:M10 10h28v32H10z|b9c1c8:M7 4h34v7H7zM7 39h34v6H7z|8a4b2b:M14 17h6v8h-6zM23 16h7v7h-7zM14 28h8v6h-8zM25 26h5v8h-5z|d:M33 11h5v28h-5z'],
 linser:['Linser',pase('ef8a3c','b65a1a','e8642b:M15 20h5v4h-5zM23 20h5v4h-5zM18 26h5v4h-5zM26 26h5v4h-5zM15 32h5v4h-5zM23 32h5v4h-5z')],
 ris:['Ris',pase('b9d6ea','3c78a8','cdbf9f:M15 20h3v7h-3zM21 19h3v7h-3zM27 21h3v7h-3zM17 29h3v7h-3zM23 28h3v7h-3zM29 30h3v6h-3z')],
 mjol:['Mjöl','f1e6d2:M8 10h32v35H8z|d9c6a3:M8 3h32v8H8z|d9a441:M22 18h4v22h-4zM14 20l8 5v5l-8-5zM34 20l-8 5v5l8-5zM14 28l8 5v5l-8-5zM34 28l-8 5v5l8-5z|d:M35 3h5v42h-5z'],
 socker:['Socker','dfe5ea:M5 24h17v17H5zM26 24h17v17H26zM15 6h18v16H15z|e58fb0:M8 27h11v3H8zM29 27h11v3H29zM18 9h12v3H18z|d:M17 24h5v17h-5zM38 24h5v17h-5zM28 6h5v16h-5z'],
 gryn:['Havregryn och müsli',pase('e2b765','2f6fb5','c08a45:M15 20h6v5h-6zM24 19h6v5h-6zM17 28h6v5h-6zM26 27h5v6h-5z')],
 pasta:['Pasta','f2c14b:M2 9l17 9h10l17-9v30l-17-9H19L2 39z|c98f22:M19 18h10v12H19zM8 19l9 4v2l-9 4zM40 19l-9 4v2l9 4z|d:M46 9v30l-17-9v-5l10-1z'],
 olja:['Olja','b8b03a:M20 9h8v8l5 6v23H15V23l5-6z|2f4d24:M19 2h10v8H19z|f6efd6:M15 27h18v12H15z|5c7a2e:M21 30h6v6h-6z|d:M28 17l5 6v23h-5z'],
 krydda:['Kryddor','c4532d:M12 16h24v29H12z|3a3a3a:M14 5h20v11H14z|fff:M17 8h3v3h-3zM23 8h3v3h-3zM29 8h2v3h-2z|f6e2c4:M12 24h17v13H12z|d:M31 5h3v11h2v29h-5z'],
 salt:['Salt','eef2f5:M12 16h24v29H12z|9aa7b2:M14 5h20v11H14z|2f6fb5:M12 24h24v12H12z|fff:M17 8h3v3h-3zM23 8h3v3h-3zM29 8h2v3h-2zM20 28h8v4h-8z|d:M31 5h3v11h2v29h-5z'],
 sylt:['Sylt','a8203f:M9 15h30v30H9z|e3b34c:M7 5h34v10H7z|fbeedd:M13 22h18v15H13z|c92f55:M18 26h8v7h-8z|d:M33 5h8v10h-2v30h-6z'],
 honung:['Honung','eaa21c:M9 15h30v30H9z|f7ebcf:M7 5h34v10H7z|ffd467:M13 21h8v8h-8zM23 21h8v8h-8zM18 31h8v8h-8z|d:M33 5h8v10h-2v30h-6z'],
 ketchup:['Ketchup',flaska('d3271f','fff','fff').replace('fff:M19 2h10v8H19z','2f8a3f:M19 2h10v8H19z')],
 senap:['Senap',flaska('f0b81e','7a4a12','c4331f')],
 soja:['Soja och asiatiska såser',flaska('3a2218','e8c34a','c4331f')],
 kaffe:['Kaffe','5e3a22:M6 19h28v25H6z|c8a27c:M9 22h22v4H9z|5e3a22:M34 22h11v16H34v-5h6v-6h-6z|a9a9a9:M12 4h4v10h-4zM22 4h4v10h-4z|d:M27 19h7v25h-7z'],
 te:['Te','7fb069:M6 19h28v25H6zM34 22h11v16H34v-5h6v-6h-6z|c07a2c:M9 21h22v5H9z|8a8a8a:M19 6h2v15h-2z|e9d9a8:M14 2h12v9H14z|d:M27 19h7v25h-7z'],
 vatten:['Vatten',flaska('9fd4f2','2f7fd0','2f5fb0')],
 juice:['Juice',kartong('f79a2b','5a9a3f','f07a1e')],
 lask:['Läsk','8f1f24:M11 8h26v32l-3 6H14l-3-6z|c9cfd4:M13 2h22l2 6H11z|fff:M11 27l26-9v7l-26 9z|d:M31 2h4l2 6v32l-3 6h-5l2-6z'],
 ol:['Öl','eaa92a:M7 15h26v30H7z|fff6df:M5 7h7V3h8v3h8v3h7v10h-5v5h-6v-5H12v4H7z|eaa92a:M33 21h11v18H33v-5h6v-8h-6z|d:M27 19h6v26h-6zM5 16h30v3H5z'],
 vin:['Vin','2c3f2a:M20 3h8v13l6 7v23H14V23l6-7z|7a1f33:M20 2h8v9h-8z|f3e8d0:M14 27h20v12H14z|8a2440:M18 30h9v6h-9z|d:M28 16l6 7v23h-6z'],
 choklad:['Choklad','6a3d24:M10 3h28v24H10z|9a6240:M13 6h9v7h-9zM26 6h9v7h-9zM13 16h9v7h-9zM26 16h9v7h-9z|b8262b:M7 23h34v22H7z|f0c24a:M12 30h24v8H12z|d:M35 23h6v22h-6z'],
 chips:['Chips','f0b429:M8 6h32l3 5-3 28 3 6H5l3-6L5 11z|d8402f:M8 14h32l-1 12H9z|ffe59a:M15 28h12l5 4-5 6H17l-4-5z|d:M35 6h5l3 5-3 28 3 6h-8z'],
 popcorn:['Popcorn','ffe08a:M8 12h7V7h8V3h8v4h7v5h4v9H6v-9z|f5b92e:M14 13h5v4h-5zM23 8h5v4h-5zM32 13h5v4h-5z|fff:M7 19h34l-5 27H12z|d8362a:M7 19h7l3 27h-5zM20 19h8l-1 27h-6zM34 19h7l-5 27h-5z|d:M34 19h7l-5 27h-5z'],
 godis:['Godis','f49ac0:M2 12l11 7v10L2 36zM46 12l-11 7v10l11 7z|e23f7a:M13 13h22v22H13z|fff:M18 13h5v22h-5zM27 13h5v22h-5z|d:M13 30h22v5H13z'],
 kaka:['Kakor','c98a45:M15 5h18l11 11v16L33 43H15L4 32V16z|5a3218:M14 14h6v6h-6zM27 11h6v6h-6zM32 24h6v6h-6zM20 25h6v6h-6zM12 31h5v5h-5zM26 35h6v4h-6z|d:M33 5l11 11v16L33 43h-6l11-13V17z'],
 notter:['Nötter','b87a3c:M15 3h14l6 8-3 11 5 9-4 11-9 4h-8l-8-5-2-11 6-9-4-10z|8a5626:M18 8h3v5h-3zM25 8h3v5h-3zM20 16h3v4h-3zM15 28h3v6h-3zM23 27h3v6h-3zM18 37h3v5h-3zM27 36h3v5h-3z|d:M29 3l6 8-3 11 5 9-4 11-9 4h-3l7-13-3-11 3-11z'],
 glass:['Glass','d99a4e:M13 24h22L24 47z|f6a8c0:M10 15h28v11H10z|7a4a2c:M14 4h20v12H14z|a86a30:M19 26h3l5 13-2 4zM29 26h3l-6 14-1-4z|d:M34 4v12h4v10h-3L24 47l5-21V4z'],
 pizza:['Pizza','f4c04e:M6 14h36L24 46z|b5692c:M3 5h42v9H3z|cf3428:M13 18h7v7h-7zM27 17h7v7h-7zM21 29h7v7h-7z|4c9a3c:M22 20h3v4h-3zM19 26h3v3h-3z|d:M45 5v9h-3L24 46l10-32h3V5z'],
 is:['Fryst','bfe3f7:M21 2h6v44h-6zM2 21h44v6H2z|7cc0ea:M8 12l4-4 28 28-4 4zM36 8l4 4-28 28-4-4z|2f7fd0:M18 18h12v12H18z'],
 papper:['Papper','e4dccb:M14 5h24v32H14z|c8bda6:M4 9l5-4h12l5 4v24l-5 4H9l-5-4z|8a6a48:M11 16h8v10h-8z|e4dccb:M30 30h12v15H30z|d:M36 5h2v25h4v15h-3V33h-3z'],
 disk:['Diskmedel','6cc04a:M12 18h24v28H12z|2d6f3a:M20 3h8v8h-8zM16 11h16v7H16z|fff:M15 25h15v13H15z|ffd92e:M19 28h7v7h-7z|d:M31 18h5v28h-5z'],
 tvatt:['Tvättmedel','2f7fd0:M6 14h36v31H6z|a9c8e6:M14 4h22v10h-6V9H20v5h-6z|fff:M11 21h22v17H11z|f07a1e:M16 25h12v9H16z|d:M36 14h6v31h-6z'],
 tand:['Tandkräm','eaf6f8:M13 11h22l-3 27H16z|1fa3a8:M11 4h26v7H11z|d63a3a:M14 20h20l-1 7H15z|1fa3a8:M17 38h14v8H17z|d:M31 4h6v7h-2l-3 27h-1v8h-4V38z'],
 schampo:['Schampo och tvål','b48bd0:M10 17h28v28H10z|5e3f86:M18 11h12v6H18zM18 3h18v5H26v3h-8z|fff:M15 25h15v11H15z|d:M33 17h5v28h-5z'],
};
const DEP=[
 'c98a45:M3 25l5-8h14l5 8v13H3z|a8652c:M21 25l5-8h14l5 8v13H21z|ecc27e:M8 20h9v4H8zM27 20h9v4h-9z|d:M3 34h42v5H3z',
 '4c9a3c:M4 20l5-14 8 14zM30 20l8-14 6 14z|8cc63e:M16 20l1-9 7-8 7 8 1 9z|2f7d3b:M3 20h42l-4 24H7z|8cc63e:M8 27h32v4H8zM9 35h30v4H9z|d:M37 20h8l-4 24h-6z',
 'd7dde2:M2 10h30v26H8l-6-7z|7a3b2a:M30 10h17v8H30z|v:M7 14h5v5H7z|c23b35:M2 29l6 7h24v-6H8l-3-3z',
 '9aa7b2:M14 3h20v7H14zM3 20h7v4H7v8h3v4H3zM38 20h7v16h-7v-4h3v-8h-3z|cfd8df:M17 10h14l8 9v26H9V19z|2f6fd6:M9 28h30v6H9z|d:M31 10l8 9v26h-7V20z',
 'd99a4e:M9 13h30v31H9z|8a4f22:M7 4h34v9H7z|fbeedd:M14 20h16v15H14z|d99a4e:M18 24h8v7h-8z|d:M33 4h8v9h-2v31h-6z',
 '6cc6d9:M14 18h18l5 8v19H14z|e8574a:M14 5h24v7H24v6H14zM30 12h5v6h-3z|fff:M14 29h18v9H14z|d:M32 18l5 8v19h-6V18z',
 MAT.is[1],
 MAT.popcorn[1],
 MAT.godis[1],
 'f07a1e:M9 21h30l-4 25H13z|cfeaf5:M7 14h34l-1 7H8z|d8402f:M26 14l3-12h10v4h-7l-2 8z|ffc46b:M15 26h5v5h-5zM23 33h5v5h-5z|d:M33 21h6l-4 25h-5z',
 'd8b98c:M6 16h36v29H6z|8a6a48:M15 4h18v12h-5V9h-8v7h-5z|d:M35 16h7v29h-7z',
];

/* Vara till symbol. Första träffen gäller, annars avdelningens symbol. */
const TRAFF=[['sylt',/sylt|marmelad/],['knacke',/knäcke/],['pizza',/pizza/],['glass',/^glass|glasspaket|glasspinn/],['ketchup',/ketchup/],['senap',/senap/],['soja',/soja(?!dryck)|fisksås|ostronsås|hoisin|teriyaki/],['popcorn',/popcorn/],['chips',/chips|ostbågar/],['konserv',/bönor|kikärt/],['tomatburk',/(kross|passer).*tomat|passata|tomatpuré/],['schampo',/schampo|balsam$|tvål/],['tand',/tand/],['tvatt',/tvätt|sköljmedel/],['disk',/disk/],['papper',/toapapper|hushållspapper|servett/],['juice',/juice|smoothie/],['vin',/vin$|bubbel$|champagne|cava|prosecco|glögg/],['lask',/läsk|cola|must$|tonic/],['ol',/^öl$|lättöl|folköl/],['korv',/korv|chorizo/],['kyckling',/kyckling/],['rakor',/räk/],['lax',/lax/],['fisk',/torsk|sej|fisk|sill|makrill|kolja|tonfisk/],['bacon',/bacon|sidfläsk/],['skinka',/skinka|salami|pålägg/],['fars',/färs/],['kott',/kött|filé|biff|stek|kotlett|högrev/],['blabar',/blåbär/],['jordgubb',/jordgubb/],['bar',/hallon|björnbär|\bbär/],['honung',/honung|sirap/],['tomat',/tomat/],['notter',/nöt|mandl/],['bagare',/fraiche|gräddfil|smetana/],['yoghurt',/yoghurt|kvarg|\bfil$|skyr/],['havre',/havre(mjölk|dryck)|sojadryck|mandeldryck/],['gradde',/grädde/],['mjolk',/mjölk$/],['agg',/^ägg$/],['smor',/smör$|margarin/],['vitost',/feta|mozzarella|halloumi|ricotta/],['ost',/ost$|cheddar|parmesan|brie/],['rodlok',/rödlök/],['vitlok',/vitlök/],['purjo',/purjo|salladslök/],['lok',/lök$/],['sotpotatis',/sötpotatis/],['potatis',/potatis/],['sparris',/sparris/],['ort',/dill|persilja|basilika|koriander|timjan|rosmarin|gräslök/],['citron',/citron/],['lime',/lime/],['apelsin',/apelsin|clementin|mandarin/],['banan',/banan/],['apple',/äpple/],['paron',/päron/],['druvor',/druvor/],['paprika',/^paprika$|röd paprika/],['gurka',/gurka|zucchini/],['morot',/morot|morötter/],['broccoli',/broccoli/],['avokado',/avokado/],['svamp',/svamp|champinjon|kantarell/],['ingefara',/ingefära/],['majs',/majs(?!stärk)/],['artor',/ärtor|sockerärt/],['sallad',/sallad|spenat|ruccola|kål$/],['choklad',/choklad/],['godis',/godis|lakrits|kola$/],['kaka',/kakor|digestive|\bkex$/],['bulle',/bull(e|ar)$/],['pasta',/pasta|spagetti|makaron/],['linser',/linser/],['ris',/ris$/],['mjol',/mjöl$/],['socker',/socker$/],['gryn',/gryn|müsli|granola|flingor/],['olja',/olja/],['salt',/salt$/],['krydda',/peppar|krydd|curry|kanel|oregano|spiskummin|paprikapulver|chili/],['kaffe',/kaffe|espresso/],['te',/\bte$/],['vatten',/vatten/],['brod',/bröd|limpa|levain|fralla/],['is',/^is$/]];
const rita=(d,s=36)=>`<svg class="mat" style="width:${s}px;height:${s}px" viewBox="0 0 48 48" aria-hidden="true">${d.split('|').map(p=>{const[f,v]=p.split(':');return`<path fill="${TON[f]||'#'+f}" d="${v}"/>`}).join('')}</svg>`;
const bild=(n,d,s)=>{const t=n.toLowerCase(),x=TRAFF.find(x=>x[1].test(t));return rita(x?MAT[x[0]][1]:DEP[d],s)};

window.OKS={SYM,sym,gissa,P,ic,MAT,DEP,TRAFF,rita,bild};
})();

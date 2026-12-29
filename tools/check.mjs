import { readFileSync, readdirSync, existsSync, statSync } from 'node:fs';
import { join, relative, sep } from 'node:path';

const root = 'dist';
const base = '/ball-wiki';
const files = readdirSync(root, { recursive: true }).map((file) => join(root, file)).filter((file) => file.endsWith('.html'));
const pages = new Map(files.map((file) => [file, readFileSync(file, 'utf8')]));
const ids = new Map([...pages].map(([file, html]) => [file, new Set([...html.matchAll(/\sid="([^"]+)"/g)].map((found) => found[1]))]));
const problems = [];
let links = 0;
const outside = new Set();
for (const [file, html] of pages) {
	const here = '/' + relative(root, file).split(sep).join('/').replace(/index\.html$/, '');
	const body = html.replace(/<script[\s\S]*?<\/script>/g, '');
	for (const [, kind, raw] of body.matchAll(/\s(href|src)="([^"]*)"/g)) {
		const value = raw.replaceAll('&amp;', '&');
		if (/^(https?:|mailto:|data:)/.test(value)) {
			if (kind === 'href') outside.add(value);
			continue;
		}
		links += 1;
		const [path, anchor] = value.split('#');
		if (path && !path.startsWith(`${base}/`) && path !== base) {
			problems.push(`${here}: ${value} leaves ${base}`);
			continue;
		}
		let target = path ? join(root, decodeURIComponent(path.slice(base.length))) : file;
		if (existsSync(target) && statSync(target).isDirectory()) target = join(target, 'index.html');
		if (!existsSync(target)) problems.push(`${here}: ${value} does not exist`);
		else if (anchor && target.endsWith('.html') && !ids.get(target)?.has(decodeURIComponent(anchor))) problems.push(`${here}: nothing is called ${value}`);
	}
	for (const [tag] of body.matchAll(/<img\b[^>]*>/g)) if (!/\salt[=\s>]/.test(tag)) problems.push(`${here}: a picture without words, ${tag.slice(0, 90)}`);
	if (/undefined|NaN|\[object/.test(body.replace(/<[^>]+>/g, ' '))) problems.push(`${here}: shows undefined, NaN or an object`);
}
console.log(`${pages.size} pages, ${links} links and pictures`);
for (const link of [...outside].filter((each) => !each.includes('github.io')).sort()) console.log('  outside:', link);
for (const problem of new Set(problems)) console.log('PROBLEM', problem);
process.exit(problems.length ? 1 : 0);

// @ts-check
import { defineConfig } from 'astro/config';
import starlight from '@astrojs/starlight';
import { withBase } from './src/lib/with-base.mjs';

const base = '/ball-wiki';
const site = 'https://Andrewwwwwwwwwwwwwww.github.io';

export default defineConfig({
	site,
	base,
	markdown: { rehypePlugins: [[withBase, { base }]] },
	integrations: [
		starlight({
			title: 'Ball Incremental Wiki',
			description: 'Everything about the Roblox game [Medieval] Ball Incremental: stages, gear, classes, fans, guilds and more.',
			logo: { src: './src/assets/icon.png', alt: '' },
			favicon: '/favicon.png',
			customCss: [
				'@fontsource/grenze-gotisch/700.css',
				'@fontsource-variable/fredoka/index.css',
				'./src/styles/wiki.css',
			],
			components: { Footer: './src/components/Footer.astro' },
			head: [{ tag: 'meta', attrs: { property: 'og:image', content: `${site}${base}/title.png` } }],
			lastUpdated: false,
			sidebar: [
				{
					label: 'Start here',
					items: [
						{ label: 'Getting started', slug: 'start' },
						{ label: 'What opens when', slug: 'unlocks' },
						{ label: 'Codes', slug: 'codes' },
						{ label: 'Questions and answers', slug: 'faq' },
					],
				},
				{
					label: 'The road',
					items: [
						{ label: 'Worlds and bosses', slug: 'worlds' },
						{ label: 'Checkpoints', slug: 'checkpoints' },
						{ label: 'Crowns', slug: 'crowns' },
						{ label: 'The Journey', slug: 'journey' },
						{ label: 'Badges', slug: 'badges' },
					],
				},
				{
					label: 'Getting stronger',
					items: [
						{ label: 'Gear', slug: 'gear' },
						{ label: 'The chest and Auto', slug: 'chest' },
						{
							label: 'Classes',
							items: [
								{ label: 'How classes work', slug: 'classes' },
								{ label: 'Knight', slug: 'classes/knight' },
								{ label: 'Archer', slug: 'classes/archer' },
								{ label: 'Rogue', slug: 'classes/rogue' },
								{ label: 'Wizard', slug: 'classes/wizard' },
							],
						},
						{ label: 'Fans', slug: 'fans' },
						{ label: 'Fan traits', slug: 'traits' },
						{ label: 'Gem Stones', slug: 'gems' },
						{ label: 'Research', slug: 'research' },
						{ label: 'Wings', slug: 'wings' },
						{ label: 'The Forge', slug: 'forge' },
					],
				},
				{
					label: 'Things to do',
					items: [
						{ label: 'Every day', slug: 'daily' },
						{ label: 'Dungeons', slug: 'dungeons' },
						{ label: 'The Endless Race', slug: 'race' },
						{ label: 'Boss Rush and relics', slug: 'bossrush' },
						{ label: 'PvP and leagues', slug: 'pvp' },
						{ label: 'Guilds', slug: 'guilds' },
						{ label: 'Guild wars', slug: 'wars' },
					],
				},
				{
					label: 'Shop and looks',
					items: [
						{ label: 'The Shop', slug: 'shop' },
						{ label: 'Passes and packs', slug: 'passes' },
						{ label: 'VIP', slug: 'vip' },
						{ label: 'My Look', slug: 'look' },
					],
				},
			],
		}),
	],
});

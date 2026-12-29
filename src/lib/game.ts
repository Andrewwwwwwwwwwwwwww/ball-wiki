import game from '../data/game.json';
import art from '../data/art.json';

export { game };
export const sizes = art as unknown as Record<string, [number, number]>;

export const path = (to: string) => import.meta.env.BASE_URL.replace(/\/$/, '') + to;
export const num = (value: number) => value.toLocaleString('en-US', { maximumFractionDigits: 2 });
export const percent = (value: number) => (value === 0 ? '-' : `${num(value)}%`);

export function time(minutes: number): string {
	if (minutes === 0) return '-';
	if (minutes < 60) return `${num(minutes)} min`;
	const hours = Math.floor(minutes / 60);
	const rest = Math.round(minutes % 60);
	if (hours < 48) return rest ? `${hours} h ${rest} min` : `${hours} h`;
	const days = Math.floor(hours / 24);
	return hours % 24 ? `${days} d ${hours % 24} h` : `${days} d`;
}

export const rarities = game.rarities.map((each) => each.name);

export const kinds: Record<string, [string, string]> = {
	keys: ['Key', 'keys'],
	coins: ['Coin', 'coins'],
	gems: ['Gem', 'gems'],
	exp: ['ClassExp', 'Class Exp'],
	books: ['SkillBook', 'skill books'],
	tokens: ['FanToken', 'fan tokens'],
	shards: ['Shard', 'shards'],
	potions: ['Potion', 'potions'],
	feathers: ['Feather', 'feathers'],
	orbs: ['CrystalBall', 'crystal balls'],
	scrolls: ['Scroll', 'scrolls'],
};

import game from '../data/game.json';
import art from '../data/art.json';

export { game };
export const sizes = art as unknown as Record<string, [number, number]>;

export const path = (to: string) => import.meta.env.BASE_URL.replace(/\/$/, '') + to;
export const num = (value: number) => value.toLocaleString('en-US', { maximumFractionDigits: 2 });
/** Large numbers like the game writes them: 2.35m, 46.63b */
export function short(value: number): string {
	for (const [size, letter] of [[1e15, 'q'], [1e12, 't'], [1e9, 'b'], [1e6, 'm']] as const) {
		if (value >= size) return num(Number((value / size).toFixed(value / size >= 100 ? 1 : 2))) + letter;
	}
	return num(value);
}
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
	ore: ['Ore', 'ore'],
	dust: ['Dust', 'dust'],
};

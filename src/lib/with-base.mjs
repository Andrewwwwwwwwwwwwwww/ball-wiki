// adds the base path to links and images
export function withBase({ base }) {
	const front = base.replace(/\/$/, '');
	const moved = (value) =>
		typeof value === 'string' && value.startsWith('/') && !value.startsWith(`${front}/`) ? front + value : value;
	const walk = (node) => {
		for (const key of ['href', 'src']) {
			if (node.properties?.[key]) node.properties[key] = moved(node.properties[key]);
		}
		for (const each of node.attributes ?? []) {
			if (each.name === 'href' || each.name === 'src') each.value = moved(each.value);
		}
		for (const child of node.children ?? []) walk(child);
	};
	return (tree) => walk(tree);
}

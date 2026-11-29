import rss from '@astrojs/rss';
import type { APIContext } from 'astro';
import { SITE, getPosts } from '../lib/posts';

export async function GET(context: APIContext) {
  const posts = await getPosts();
  return rss({
    title: 'kwatch blog',
    description: 'Notes on finding the cause of Kubernetes failures.',
    site: context.site ?? SITE,
    items: posts.map((p) => ({
      title: p.data.title,
      description: p.data.description,
      pubDate: p.data.date,
      link: `${SITE}/${p.id}`,
      customData: `<guid isPermaLink="true">${SITE}/${p.id}</guid><dc:creator>${p.data.author}</dc:creator>`,
      categories: p.data.tags,
    })),
    xmlns: { dc: 'http://purl.org/dc/elements/1.1/', atom: 'http://www.w3.org/2005/Atom' },
    customData: `<language>en</language><lastBuildDate>${(posts[0]?.data.updated ?? posts[0]?.data.date ?? new Date()).toUTCString()}</lastBuildDate><atom:link href="${SITE}/rss.xml" rel="self" type="application/rss+xml"/>`,
  });
}

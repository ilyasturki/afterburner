---
name: writing-blog
description: Write a blog post, article or essay in the user's voice, built by interviewing them, and the post's twin in a second language.
---

# Writing blog posts

Long-form under the user's name, written in their first language, then given a twin when their site is bilingual. It fails when it reads like a balanced, forgettable LLM essay instead of them thinking out loud. Read the shared rules in [../writing/references/prose.md](../writing/references/prose.md) every time.

## Material

Interview them first ([../writing/references/interview.md](../writing/references/interview.md)) unless they already supplied the substance. They have often said it better in public already: echo their real phrasings rather than inventing arguments.

## Voice

Their casual samples in `~/.claude/voice/`, carried into full sentences, normal capitalisation and real sections. First person, takes a side, allowed to be unfair and funny. Oral markers stay. About 500-800 words.

## Site format

The post follows the site it goes on: read its content schema, one published post and how that post references its images, and match them. Illustrations map to specific arguments, each with alt text and a caption in the user's voice. A tool behaviour shown in a schema is a claim: verify it.

## Loop

Hand back the draft as a Markdown file (or a code block if they want only the text), then the next interview round: the questions the draft raised. Done when they say so, then write the twin.

## Twin

The first-language post is the original; the other is its translation.

- Frontmatter: what the site's schema asks of a translation. Date, tags and images stay the original's.
- Body: reads as if they had written it in that language. Faithful, their register and humour, nothing added or smoothed. A detail that only makes sense in the original language gets the lightest adaptation that keeps the meaning. Alt texts, captions and code comments are translated too; internal links point to the twin's pages.
- Assets: every image holding text gets a translated copy, referenced from the twin. An image with no text keeps its single file.
- One humanizer pass on the twin.

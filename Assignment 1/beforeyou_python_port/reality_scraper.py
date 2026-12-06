"""Fetch a small set of public search snippets through the configured browser."""

from __future__ import annotations

import os
from urllib.parse import quote_plus

from playwright.async_api import async_playwright


async def scrape_reality_signals(query: str) -> str:
    """Use Lightpanda's CDP endpoint when a key is configured.

    Search snippets are public, untrusted input. They are only passed to the model
    as evidence to analyze; they never become system instructions or tool commands.
    """
    token = os.getenv("LIGHTPANDA_API_KEY")
    if not token:
        return "No live search snippets were available."

    browser = None
    try:
        async with async_playwright() as playwright:
            browser = await playwright.chromium.connect_over_cdp(
                f"wss://uswest.cloud.lightpanda.io/ws?token={token}",
                timeout=15_000,
            )
            context = browser.contexts[0] if browser.contexts else await browser.new_context()
            page = await context.new_page()
            search_terms = quote_plus(f"{query} reddit experience outcome feedback")
            await page.goto(
                f"https://www.google.com/search?q={search_terms}",
                wait_until="domcontentloaded",
                timeout=15_000,
            )

            try:
                await page.locator("#search").wait_for(timeout=5_000)
            except Exception:
                pass

            snippets = await page.locator(
                "div.VwiC3b, div.g, span.STryDs, .BNeawe"
            ).all_inner_texts()
            cleaned_snippets = [snippet.strip() for snippet in snippets if snippet.strip()]
            return "\n---\n".join(cleaned_snippets[:10])[:6_000] or "No useful snippets found."
    except Exception:
        # Keep provider details and the browser token out of API responses and logs.
        return "Live search was unavailable for this request."
    finally:
        if browser is not None:
            try:
                await browser.close()
            except Exception:
                pass

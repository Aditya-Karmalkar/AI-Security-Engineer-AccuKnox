"""Small async client for the Mistral chat-completions endpoint."""

from __future__ import annotations

import os

import httpx


class MistralServiceError(RuntimeError):
    """Raised when the model provider is unavailable or returns bad data."""


async def complete_chat(
    messages: list[dict[str, str]], *, json_mode: bool = False
) -> str:
    api_key = os.getenv("MISTRAL_API_KEY")
    if not api_key:
        raise MistralServiceError("The model service is not configured.")

    payload: dict[str, object] = {
        "model": os.getenv("MISTRAL_MODEL", "mistral-large-latest"),
        "messages": messages,
    }
    if json_mode:
        payload["response_format"] = {"type": "json_object"}

    timeout_seconds = float(os.getenv("MISTRAL_TIMEOUT_SECONDS", "45"))
    try:
        async with httpx.AsyncClient(timeout=timeout_seconds) as client:
            response = await client.post(
                "https://api.mistral.ai/v1/chat/completions",
                headers={"Authorization": f"Bearer {api_key}"},
                json=payload,
            )
            response.raise_for_status()
            data = response.json()
    except (httpx.HTTPError, ValueError) as error:
        raise MistralServiceError("The model service could not complete the request.") from error

    try:
        content = data["choices"][0]["message"]["content"]
    except (KeyError, IndexError, TypeError) as error:
        raise MistralServiceError("The model service returned an unexpected response.") from error

    if not isinstance(content, str) or not content.strip():
        raise MistralServiceError("The model service returned an empty response.")
    return content

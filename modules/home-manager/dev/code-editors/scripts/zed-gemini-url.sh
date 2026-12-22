#!/usr/bin/env bash

settings=$1
for p in /run/agenix /run/secrets; do
	if [ -f "$p/gemini_base_url" ] && [ -f "$settings" ]; then
		url=$(cat "$p/gemini_base_url")
		jq --arg url "$url/v1" '.language_models.openai_compatible["gemini-web2api"].api_url = $url' "$settings" >"$settings.tmp"
		mv -f "$settings.tmp" "$settings"
		break
	fi
done

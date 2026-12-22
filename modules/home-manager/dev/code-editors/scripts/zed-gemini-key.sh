# shellcheck shell=bash
# Sourced by the zeditor wrapper, which runs with errexit

if [ -z "${GEMINI_WEB2API_API_KEY:-}" ]; then
	for p in /run/agenix /run/secrets; do
		if [ -r "$p/gemini_api_key" ]; then
			GEMINI_WEB2API_API_KEY=$(cat "$p/gemini_api_key")
			export GEMINI_WEB2API_API_KEY
			break
		fi
	done
fi

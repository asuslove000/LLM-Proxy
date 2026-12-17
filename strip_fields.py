from litellm.integrations.custom_logger import CustomLogger


class StripUnsupportedFields(CustomLogger):
    """Strip non-standard VS Code message fields (e.g. cot_id) before forwarding."""

    _ALLOWED_MSG_KEYS = {
        "role",
        "content",
        "name",
        "tool_calls",
        "tool_call_id",
        "function_call",
    }

    async def async_pre_call_hook(self, user_api_key_dict, cache, data, call_type):
        messages = data.get("messages")
        if isinstance(messages, list):
            for msg in messages:
                if isinstance(msg, dict):
                    for key in list(msg.keys()):
                        if key not in self._ALLOWED_MSG_KEYS:
                            msg.pop(key, None)
        return data


proxy_handler_instance = StripUnsupportedFields()

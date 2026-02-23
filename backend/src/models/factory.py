from langchain.chat_models import BaseChatModel

from src.config import get_app_config
from src.reflection import resolve_class


def create_chat_model(name: str | None = None, thinking_enabled: bool = False, **kwargs) -> BaseChatModel:
    """Create a chat model instance from the config.

    Args:
        name: The name of the model to create. If None, the first model in the config will be used.

    Returns:
        A chat model instance.
    """
    config = get_app_config() // 读取 config.yaml 中的模型配置
    if name is None:
        name = config.models[0].name
    model_config = config.get_model_config(name)
    if model_config is None:
        raise ValueError(f"Model {name} not found in config") from None
    // 通过反射，根据 model_config.use 中的 class 路径，创建 model 实例
    model_class = resolve_class(model_config.use, BaseChatModel)
    model_settings_from_config = model_config.model_dump(
        exclude_none=True,
        exclude={
            "use",
            "name",
            "display_name",
            "description",
            "supports_thinking",
            "when_thinking_enabled",
            "supports_vision",
        },
    )
    if thinking_enabled and model_config.when_thinking_enabled is not None:
        if not model_config.supports_thinking:
            raise ValueError(f"Model {name} does not support thinking. Set `supports_thinking` to true in the `config.yaml` to enable thinking.") from None
        model_settings_from_config.update(model_config.when_thinking_enabled)
    // **表示把model_settings_from_config中的键值对，解包成关键字参数，传给 model_class 的构造函数
    // 例如，model_settings_from_config = {"api_key": "1234567890"}，则 model_class 的构造函数会收到 api_key=1234567890 这个关键字参数
    model_instance = model_class(**kwargs, **model_settings_from_config)
    return model_instance

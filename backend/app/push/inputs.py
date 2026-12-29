from uuid import UUID

from app.core.validation import Dto


class PushSubscriptionInput(Dto):
    """The phone that takes the notifications of this session"""

    subscription_id: UUID
    server_reminders: bool = False

from abc import ABC, abstractmethod


class EmailDeliveryError(Exception):
    """The provider did not take the email"""

    def __init__(self, message: str, *, rejected: bool = False):
        super().__init__(message)
        # False when it may still have left
        self.rejected = rejected


class EmailSender(ABC):

    @abstractmethod
    def send(self, to: str, subject: str, text: str, html: str) -> None:
        """Send one email or raise EmailDeliveryError"""

from contextlib import nullcontext
from dataclasses import dataclass

from app.auth.codes import CodeSent, CodeService
from app.auth.identity import Identity
from app.auth.service import SessionService
from app.auth.tokens import IssuedSession
from app.core import metrics
from app.core.errors import NotFound, ValidationFailed
from app.users.store import User, UserStore


@dataclass(frozen=True)
class SignInResult:

    session: IssuedSession
    user: User
    created: bool


class SignInService:
    """Signs a person in with an emailed code or with Google or Apple"""

    def __init__(
        self,
        codes: CodeService,
        user_store: UserStore,
        session_service: SessionService,
        clock,
        *,
        verifiers=None,
        apple_tokens=None,
        transaction=nullcontext,
    ):
        self._codes = codes
        self._users = user_store
        self._sessions = session_service
        self._clock = clock
        self._verifiers = verifiers or {}
        self._apple = apple_tokens
        self._transaction = transaction

    def send_code(
        self, login: str, verification_id: str | None = None, **asker
    ) -> CodeSent:
        """Email a code to the address or to the account of the username"""
        email = login if "@" in login else self._email_of(login)
        return self._codes.send(email, verification_id, **asker)

    def _email_of(self, username: str) -> str:
        user = self._users.find_by_username(username)
        if user is None or user.email is None:
            raise NotFound(
                "No account has this username.", code="username_not_found"
            )
        return user.email

    def verify_code(self, verification_id: str, code: str) -> SignInResult:
        """Start a session; the first one of an email makes its account"""
        request = self._codes.check(verification_id, code)
        with self._transaction():
            self._codes.finish(request)
            result = self._session_for(request.email)
        metrics.increment("sign_in.completed")
        return result

    def confirm_email(
        self, user_id: str, verification_id: str, code: str
    ) -> User:
        """Give an account from before emails the address of this code"""
        request = self._codes.check(verification_id, code)
        with self._transaction():
            self._codes.finish(request)
            return self._users.set_email(user_id, request.email)

    def sign_in_with(
        self, provider: str, id_token: str, authorization_code: str | None
    ) -> SignInResult:
        """Start a session for the person Google or Apple vouches for"""
        verifier = self._verifiers.get(provider)
        if verifier is None:
            raise NotFound(code="identity_unavailable")
        identity = verifier.verify(id_token)
        user = self._users.find_by_identity(provider, identity.subject)
        if user is None:
            result = self._first_time(identity, authorization_code)
        else:
            session = self._sessions.create_session(user.id)
            result = SignInResult(session, user, created=False)
        metrics.increment("sign_in.completed")
        return result

    def _first_time(
        self, identity: Identity, authorization_code: str | None
    ) -> SignInResult:
        if identity.email is None:
            raise ValidationFailed(
                "Sign in with a code to this email.", code="email_code_needed"
            )
        refresh_token = None
        if identity.provider == "apple" and self._apple and authorization_code:
            refresh_token = self._apple.exchange(authorization_code)
        with self._transaction():
            result = self._session_for(identity.email)
            self._users.link_identity(
                result.user.id,
                identity.provider,
                identity.subject,
                refresh_token,
            )
        return result

    def _session_for(self, email: str) -> SignInResult:
        user, created = self._users.get_or_create_by_email(
            email, self._clock.now()
        )
        session = self._sessions.create_session(user.id)
        return SignInResult(session=session, user=user, created=created)

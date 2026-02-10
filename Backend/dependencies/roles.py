from fastapi import Depends, HTTPException, status

from models import UserRole, User
from dependencies.auth import get_current_user


def require_role(*roles: UserRole):
    """
    Usage:
    @router.post(...)
    def route(
        user: User = Depends(require_role(UserRole.SCHOOL))
    )
    """

    def role_checker(
        current_user: User = Depends(get_current_user),
    ) -> User:
        if current_user.role not in roles:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="You do not have permission to perform this action",
            )
        return current_user

    return role_checker

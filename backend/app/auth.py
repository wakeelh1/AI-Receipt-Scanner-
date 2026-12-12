from fastapi import Header, HTTPException, status
from supabase import Client, create_client
from app.config import settings


def get_supabase_admin() -> Client:
    return create_client(settings.supabase_url, settings.supabase_secret_key)


async def get_current_user_id(authorization: str = Header(...)) -> str:
    if not authorization.startswith("Bearer "):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid Authorization header format. Expected 'Bearer <token>'.",
        )

    token = authorization.replace("Bearer ", "").strip()
    supabase = get_supabase_admin()

    try:
        user_response = supabase.auth.get_user(token)
        if not user_response or not user_response.user:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Invalid or expired Supabase token.",
            )
        return user_response.user.id
    except Exception as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail=f"Authentication failed: {str(exc)}",
        ) from exc

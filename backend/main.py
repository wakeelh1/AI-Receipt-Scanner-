from fastapi import Depends, FastAPI, HTTPException, status
from fastapi.middleware.cors import CORSMiddleware
from app.auth import get_current_user_id
from app.config import settings
from app.database import create_signed_receipt_url, save_expense_record
from app.extractor import extract_receipt_data
from app.schemas import ExpenseResponse, ExtractRequest


app = FastAPI(
    title="AI Receipt Intelligence API",
    version="1.0.0",
    description="Extracts structured expense records from receipt images using Gemini.",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/")
@app.get("/health")
async def health_check():
    return {
        "status": "ok",
        "stub_mode": settings.use_stub,
    }


@app.post("/extract", response_model=ExpenseResponse, status_code=status.HTTP_201_CREATED)
async def extract_receipt(
    body: ExtractRequest,
    user_id: str = Depends(get_current_user_id),
):
    # Ensure user can only process receipts inside their own folder
    if not body.image_path.startswith(f"{user_id}/"):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Access denied to this receipt path.",
        )

    try:
        signed_url = create_signed_receipt_url(body.image_path)
        extraction = await extract_receipt_data(signed_url)
        saved_expense = save_expense_record(
            user_id=user_id,
            image_path=body.image_path,
            extraction=extraction,
        )
        return saved_expense
    except Exception as exc:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Receipt extraction failed: {str(exc)}",
        ) from exc

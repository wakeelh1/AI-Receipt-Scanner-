from app.auth import get_supabase_admin
from app.schemas import ExpenseResponse, ReceiptExtraction


def create_signed_receipt_url(image_path: str, expires_in: int = 300) -> str:
    supabase = get_supabase_admin()
    res = supabase.storage.from_("receipts").create_signed_url(image_path, expires_in)
    signed_url = res.get("signedURL") or res.get("signedUrl")
    if not signed_url:
        raise ValueError(f"Could not generate signed URL for path: {image_path}")
    return signed_url


def save_expense_record(
    user_id: str,
    image_path: str,
    extraction: ReceiptExtraction,
) -> ExpenseResponse:
    supabase = get_supabase_admin()

    payload = {
        "user_id": user_id,
        "merchant": extraction.merchant,
        "receipt_date": extraction.receipt_date,
        "line_items": [item.model_dump() for item in extraction.line_items],
        "subtotal": extraction.subtotal,
        "tax": extraction.tax,
        "total": extraction.total,
        "currency": extraction.currency,
        "image_url": image_path,
        "needs_review": extraction.needs_review,
    }

    result = supabase.table("expenses").insert(payload).execute()
    row = result.data[0]
    return ExpenseResponse(**row)

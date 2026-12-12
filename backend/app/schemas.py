from typing import List, Optional
from pydantic import BaseModel, Field


class ExtractRequest(BaseModel):
    image_path: str = Field(
        ...,
        description="Storage path inside the receipts bucket, e.g. '<user_id>/receipt.jpg'",
    )


class LineItem(BaseModel):
    name: str
    quantity: float = 1.0
    price: float


class ReceiptExtraction(BaseModel):
    merchant: Optional[str] = None
    receipt_date: Optional[str] = Field(
        None, description="ISO format YYYY-MM-DD if visible on receipt"
    )
    line_items: List[LineItem] = Field(default_factory=list)
    subtotal: Optional[float] = None
    tax: Optional[float] = None
    total: float = 0.0
    currency: str = "USD"
    needs_review: bool = False


class ExpenseResponse(ReceiptExtraction):
    id: str
    user_id: str
    image_url: str
    created_at: str

import httpx
from google import genai
from google.genai import types
from app.config import settings
from app.schemas import LineItem, ReceiptExtraction


EXTRACTION_PROMPT = """
Extract structured expense data from this receipt image.
Rules:
- Format receipt_date strictly as YYYY-MM-DD. If unreadable or missing, return null.
- Extract all visible line items with name, quantity, and price.
- Detect the 3-letter ISO currency code (e.g., USD, PKR, EUR, GBP). Default to USD if unclear.
- Set needs_review to true if the receipt is blurry, cut off, missing a merchant name, or if the total is 0 or unclear.
"""


def _get_stub_extraction() -> ReceiptExtraction:
    return ReceiptExtraction(
        merchant="Demo Coffee Roasters",
        receipt_date="2026-12-10",
        line_items=[
            LineItem(name="Iced Latte", quantity=1, price=4.50),
            LineItem(name="Almond Croissant", quantity=1, price=3.75),
        ],
        subtotal=8.25,
        tax=0.66,
        total=8.91,
        currency="USD",
        needs_review=False,
    )


async def extract_receipt_data(signed_image_url: str) -> ReceiptExtraction:
    if settings.use_stub:
        return _get_stub_extraction()

    async with httpx.AsyncClient(timeout=15.0) as http_client:
        img_resp = await http_client.get(signed_image_url)
        img_resp.raise_for_status()
        image_bytes = img_resp.content
        mime_type = img_resp.headers.get("content-type", "image/jpeg")

    client = genai.Client(api_key=settings.gemini_api_key)

    response = client.models.generate_content(
        model="gemini-3.8-flash",
        contents=[
            types.Part.from_bytes(data=image_bytes, mime_type=mime_type),
            EXTRACTION_PROMPT,
        ],
        config=types.GenerateContentConfig(
            response_mime_type="application/json",
            response_schema=ReceiptExtraction,
            temperature=0.1,
        ),
    )

    extraction = ReceiptExtraction.model_validate_json(response.text)

    if not extraction.merchant or extraction.total <= 0:
        extraction.needs_review = True

    return extraction

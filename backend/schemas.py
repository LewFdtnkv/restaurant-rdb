
from decimal import Decimal
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, Field, model_validator


class OrderCreate(BaseModel):
    order_id: int = Field(gt=0)
    order_type: Literal["зал", "навынос"]
    table_id: int | None = Field(default=None, gt=0)
    employee_id: int = Field(gt=0)
    customer_id: UUID | None = None

    @model_validator(mode="after")
    def validate_table(self):
        if self.order_type == "зал" and self.table_id is None:
            raise ValueError("Для заказа в зале необходим стол")
        return self


class OrderItemCreate(BaseModel):
    line_no: int = Field(gt=0, le=32767)
    dish_id: int = Field(gt=0)
    quantity: int = Field(gt=0, le=32767)
    note: str | None = Field(default=None, max_length=200)


class PaymentCreate(BaseModel):
    payment_id: int = Field(gt=0)
    method_id: int = Field(gt=0, le=32767)
    amount: Decimal = Field(
        gt=0,
        max_digits=12,
        decimal_places=2,
    )
    transaction_id: str | None = Field(
        default=None,
        max_length=64,
    )

from pydantic import BaseModel, EmailStr, Field
from typing import Optional

# Auth
class UserRegister(BaseModel):
    email: EmailStr
    password: str = Field(min_length=6)

class UserLogin(BaseModel):
    email: str
    password: str

class Token(BaseModel):
    access_token: str
    token_type: str = "bearer"

# Category
class CategoryBase(BaseModel):
    name: str
    color: Optional[str] = None
    icon: Optional[str] = None

class CategoryCreate(CategoryBase):
    pass

class CategoryOut(CategoryBase):
    id: int

    class Config:
        orm_mode = True  # <- Cambio importante

# Transaction
class TransactionBase(BaseModel):
    amount: float
    date: str      # "YYYY-MM-DD"
    type: str      # "income" | "expense"
    description: Optional[str] = None
    category_id: int

class TransactionCreate(TransactionBase):
    pass

class TransactionOut(TransactionBase):
    id: int
    user_id: int

    class Config:
        orm_mode = True  # <- Cambio importante

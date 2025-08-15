# backend/app/main.py
from fastapi import FastAPI, Depends, HTTPException, status
from fastapi.middleware.cors import CORSMiddleware
from fastapi.security import OAuth2PasswordRequestForm
from sqlalchemy.orm import Session
from passlib.context import CryptContext  # ← agregado para hash de contraseñas

from app.database import Base, engine, get_db
from app.models import User, Category, Transaction
from app.schemas import (
    UserRegister, UserLogin, Token,
    CategoryCreate, CategoryOut,
    TransactionCreate, TransactionOut
)
from app.auth import (
    create_password_hash, verify_password,
    create_access_token, get_current_user
)
from app.seed import seed_categories

# Crear tablas en la base de datos
Base.metadata.create_all(bind=engine)

app = FastAPI(title="Gasto360 API", version="1.0.0")

# Configurar CORS (ajustar en producción)
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ---------- STARTUP: Seed categorías por defecto ----------
@app.on_event("startup")
def on_startup():
    db: Session = next(get_db())
    try:
        seed_categories(db)
    finally:
        db.close()

# ---------- AUTH ----------
@app.post("/register", response_model=Token)
def register(user_in: UserRegister, db: Session = Depends(get_db)):
    exists = db.query(User).filter(User.email == user_in.email).first()
    if exists:
        raise HTTPException(status_code=400, detail="Email ya registrado")
    user = User(
        email=user_in.email,
        password_hash=create_password_hash(user_in.password)
    )
    db.add(user)
    db.commit()
    db.refresh(user)
    token = create_access_token(user.id)
    return {"access_token": token, "token_type": "bearer"}

@app.post("/login", response_model=Token)
def login(user_data: UserLogin, db: Session = Depends(get_db)):
    user = db.query(User).filter(User.email == user_data.email).first()
    if not user or not verify_password(user_data.password, user.password_hash):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Credenciales inválidas")
    token = create_access_token(user.id)
    return {"access_token": token, "token_type": "bearer"}

# ---------- CATEGORIES ----------
@app.get("/categories", response_model=list[CategoryOut])
def list_categories(db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    return db.query(Category).all()

@app.post("/categories", response_model=CategoryOut)
def create_category(cat: CategoryCreate, db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    c = Category(name=cat.name, color=cat.color, icon=cat.icon)
    db.add(c)
    db.commit()
    db.refresh(c)
    return c

@app.put("/categories/{cat_id}", response_model=CategoryOut)
def update_category(cat_id: int, cat: CategoryCreate, db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    c = db.get(Category, cat_id)
    if not c:
        raise HTTPException(404, "Categoría no encontrada")
    c.name, c.color, c.icon = cat.name, cat.color, cat.icon
    db.commit()
    db.refresh(c)
    return c

@app.delete("/categories/{cat_id}")
def delete_category(cat_id: int, db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    c = db.get(Category, cat_id)
    if not c:
        raise HTTPException(404, "Categoría no encontrada")
    db.delete(c)
    db.commit()
    return {"ok": True}

# ---------- TRANSACTIONS ----------
@app.get("/transactions", response_model=list[TransactionOut])
def list_transactions(db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    return db.query(Transaction).filter(Transaction.user_id == user.id).order_by(Transaction.date.desc()).all()

@app.post("/transactions", response_model=TransactionOut)
def create_transaction(tx: TransactionCreate, db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    c = db.get(Category, tx.category_id)
    if not c:
        raise HTTPException(400, "Categoría inválida")
    t = Transaction(**tx.dict(), user_id=user.id)
    db.add(t)
    db.commit()
    db.refresh(t)
    return t

@app.put("/transactions/{tx_id}", response_model=TransactionOut)
def update_transaction(tx_id: int, tx: TransactionCreate, db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    t = db.get(Transaction, tx_id)
    if not t or t.user_id != user.id:
        raise HTTPException(404, "Transacción no encontrada")
    for k, v in tx.dict().items():
        setattr(t, k, v)
    db.commit()
    db.refresh(t)
    return t

@app.delete("/transactions/{tx_id}")
def delete_transaction(tx_id: int, db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    t = db.get(Transaction, tx_id)
    if not t or t.user_id != user.id:
        raise HTTPException(404, "Transacción no encontrada")
    db.delete(t)
    db.commit()
    return {"ok": True}

# ---------- USER PROFILE ENDPOINTS ----------
pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")

@app.get("/user/profile")
async def get_user_profile(current_user: User = Depends(get_current_user)):
    """Obtener perfil del usuario actual"""
    return {"id": current_user.id, "email": current_user.email}

@app.put("/user/update-email")
async def update_email(request: dict, current_user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    """Actualizar email del usuario"""
    current_password = request.get("current_password")
    new_email = request.get("new_email")
    
    if not current_password or not new_email:
        raise HTTPException(status_code=400, detail="Faltan datos requeridos")
    
    # Verificar contraseña actual
    user = db.get(User, current_user.id)
    if not user or not pwd_context.verify(current_password, user.password_hash):
        raise HTTPException(status_code=401, detail="Contraseña actual incorrecta")
    
    # Verificar que el nuevo email no esté en uso
    exists = db.query(User).filter(User.email == new_email, User.id != current_user.id).first()
    if exists:
        raise HTTPException(status_code=400, detail="El email ya está en uso")
    
    # Actualizar email
    user.email = new_email
    db.commit()
    db.refresh(user)
    
    return {"message": "Email actualizado exitosamente"}

@app.put("/user/update-password")
async def update_password(request: dict, current_user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    """Actualizar contraseña del usuario"""
    current_password = request.get("current_password")
    new_password = request.get("new_password")
    
    if not current_password or not new_password:
        raise HTTPException(status_code=400, detail="Faltan datos requeridos")
    
    if len(new_password) < 6:
        raise HTTPException(status_code=400, detail="La nueva contraseña debe tener al menos 6 caracteres")
    
    # Verificar contraseña actual
    user = db.get(User, current_user.id)
    if not user or not pwd_context.verify(current_password, user.password_hash):
        raise HTTPException(status_code=401, detail="Contraseña actual incorrecta")
    
    # Hashear nueva contraseña
    user.password_hash = pwd_context.hash(new_password)
    db.commit()
    db.refresh(user)
    
    return {"message": "Contraseña actualizada exitosamente"}

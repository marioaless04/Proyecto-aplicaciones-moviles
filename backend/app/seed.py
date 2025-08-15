from sqlalchemy.orm import Session
from app.models import Category
from app.database import Base, engine

DEFAULT_CATEGORIES = [
    {"name": "Comida", "color": "#FF7043", "icon": "restaurant"},
    {"name": "Transporte", "color": "#29B6F6", "icon": "directions_bus"},
    {"name": "Hogar", "color": "#66BB6A", "icon": "home"},
    {"name": "Entretenimiento", "color": "#AB47BC", "icon": "movie"},
    {"name": "Salud", "color": "#EF5350", "icon": "health_and_safety"},
    {"name": "Nómina", "color": "#4CAF50", "icon": "work"},          # ← NUEVA
    {"name": "Otros", "color": "#9E9E9E", "icon": "category"},       # ← NUEVA
]

def seed_categories(db: Session):
    # Crear solo las categorías que no existan
    for cat_data in DEFAULT_CATEGORIES:
        exists = db.query(Category).filter(Category.name == cat_data["name"]).first()
        if not exists:
            db.add(Category(**cat_data))
    db.commit()

if __name__ == "__main__":
    # Crear tablas si no existen
    Base.metadata.create_all(bind=engine)
    
    from sqlalchemy.orm import sessionmaker
    SessionLocal = sessionmaker(bind=engine)
    db = SessionLocal()
    seed_categories(db)
    db.close()
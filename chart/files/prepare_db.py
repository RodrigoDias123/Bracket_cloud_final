# Prepara a base de dados uma só vez, antes de a API arrancar. Pode repetir-se sem
# estragar nada: se já houver tabelas, só corre as migrações que faltarem.
import asyncio

from bracket.database import database
from bracket.utils.alembic import alembic_run_migrations
from bracket.utils.db_init import init_db_when_empty


async def main() -> None:
    await database.connect()
    # Com a base de dados vazia, cria as tabelas e a conta de administrador.
    await init_db_when_empty()
    await database.disconnect()


asyncio.run(main())
alembic_run_migrations()
print("Base de dados pronta")
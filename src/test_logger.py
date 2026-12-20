from logger_config import get_logger

logger = get_logger("test")

logger.info("Logging system started")
logger.warning("This is a sample warning")
logger.error("This is a sample error")

print("Logger test completed")
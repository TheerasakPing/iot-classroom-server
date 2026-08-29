from fastapi import FastAPI, Header, HTTPException
import uvicorn

app = FastAPI(title='IoT Classroom API')

TOKENS = {
    'student001-token': 'student001',
    'student002-token': 'student002'
}

@app.post('/telemetry')
def telemetry(data: dict, authorization: str = Header(None)):
    if not authorization or authorization.replace('Bearer ','') not in TOKENS:
        raise HTTPException(401, 'Invalid token')
    student = TOKENS[authorization.replace('Bearer ','')]
    return {'status':'ok','owner':student,'saved':True}

@app.get('/health')
def health():
    return {'status':'ok'}

if __name__ == '__main__':
    uvicorn.run(app, host='0.0.0.0', port=8000)

# Drives SubCraft (https://github.com/sparx1981/subcraft) without its window.
# Build it with: cargo build --release -p subcraft-mcp
import json,os,subprocess

class SubCraft:
    """Talks to subcraft-mcp: one JSON message per line."""
    def __init__(self,program,scratch):
        self.count=0
        home=dict(os.environ,SUBCRAFT_LIBRARY=os.path.join(scratch,"library"))
        self.run=subprocess.Popen([program],stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.DEVNULL,text=True,bufsize=1,env=home)
        self.ask("initialize",{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"tidehawk","version":"1"}})
        self.say({"jsonrpc":"2.0","method":"notifications/initialized"})
    def say(self,message):
        self.run.stdin.write(json.dumps(message)+"\n")
        self.run.stdin.flush()
    def ask(self,method,params):
        self.count+=1
        self.say({"jsonrpc":"2.0","id":self.count,"method":method,"params":params})
        for line in self.run.stdout:
            answer=json.loads(line)
            if answer.get("id")!=self.count: continue
            if "error" in answer: raise SystemExit(answer["error"])
            return answer["result"]
        raise SystemExit("SubCraft stopped")
    def __call__(self,tool,**arguments):
        answer=self.ask("tools/call",{"name":tool,"arguments":arguments})
        text="\n".join(part["text"] for part in answer["content"] if part["type"]=="text")
        if answer.get("isError"): raise SystemExit(f"{tool}: {text}")
        return text

def noise(kind,scale,seed,balance=.5,contrast=0.,invert=False):
    return {"kind":kind,"scale":scale,"seed":seed,"balance":balance,"contrast":contrast,"invert":invert}
def fill(pattern,wide=1,tall=1): return {"type":"fill","value":1.,"procedural":pattern,"projection":{"mode":"uv","scale":[wide,tall]}}
def sieve(kind,**settings): return {"type":"filter","kind":kind,**settings}

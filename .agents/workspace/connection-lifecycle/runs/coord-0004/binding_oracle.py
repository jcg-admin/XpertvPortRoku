"""Modelo mínimo de resultados normativos. Tokens aquí son tuplas de prueba,
no credenciales reales. La exclusión mutua se exige a la implementación."""
class Oracle:
    def __init__(self,epoch,owner,capacity=4096):
        self.epoch=epoch;self.owner=owner;self.capacity=capacity;self.now=0
        self.rows={};self.keys={};self.high={};self.fence=0;self.active=None;self.pending=None;self.retired=[];self.lease=0
    def issue(self,epoch,who,identity,seq,payload):
        if epoch!=self.epoch:return 409,None
        if who!=self.owner:return 403,None
        key=(who,identity)
        if key in self.keys:
            t=self.keys[key]; row=self.rows[t]
            if row['seq']==seq and row['payload']==payload and row['state'] not in ('retired','cancelled') and self.now<row['deadline']:return 200,t
            return 409,None
        if seq<=self.high.get(who,0):return 409,None
        if len(self.rows)>=self.capacity:return 503,None
        self.high[who]=seq;self.fence+=1;t=(self.epoch,who,identity,self.fence)
        self.keys[key]=t;self.rows[t]={'seq':seq,'payload':payload,'deadline':self.now+60,'state':'issued','sid':None};return 200,t
    def check(self,who,t):
        if t not in self.rows:return 409
        if who!=self.owner or who!=t[1]:return 403
        return 200
    def retire(self,t,state='retired'):
        row=self.rows[t]; row['state']=state
        if self.active and self.active[0]==t:self.retired.append(self.active[1]);self.active=None
        if self.pending and self.pending[0]==t:self.pending=None
    def start(self,who,t,payload):
        c=self.check(who,t)
        if c!=200:return c
        row=self.rows[t]
        if payload!=row['payload'] or row['state'] in ('retired','cancelled'):return 409
        if row['state']=='active':return 200,row['sid']
        if row['state']=='pending':return 202,None
        if self.now>=row['deadline'] or t[3]!=self.fence:return 409
        for prior in (self.active,self.pending):
            if prior:self.retire(prior[0])
        sid=f'sid-{t[3]}';self.pending=(t,sid);row['sid']=sid;row['state']='pending';return 201,sid
    def publish(self,t,sid):
        if self.pending!=(t,sid) or t[3]!=self.fence or self.now>=self.rows[t]['deadline'] or t[1]!=self.owner:
            if self.pending==(t,sid):self.retire(t)
            return 409
        self.pending=None;self.active=(t,sid);self.rows[t]['state']='active';self.lease=self.now+90;return 200
    def cancel(self,who,t,sid=None):
        c=self.check(who,t)
        if c!=200:return c
        if sid is not None and self.rows[t]['sid']!=sid:return 409
        self.retire(t,'cancelled');return 200
    def renew(self,who,t,sid):
        c=self.check(who,t)
        if c!=200:return c
        if self.active!=(t,sid):return 409
        self.lease=self.now+90;return 200
    def advance(self,seconds):
        self.now+=seconds
        if self.active and self.now>=self.lease:self.retire(self.active[0])
        if self.pending and self.now>=self.rows[self.pending[0]]['deadline']:self.retire(self.pending[0])
    def transfer(self,who,operator):
        if not operator:return 403
        for t in list(self.rows):
            if self.rows[t]['state'] not in ('retired','cancelled'):self.retire(t)
        self.owner=who;self.fence+=1;return 200
    def disconnect(self):pass

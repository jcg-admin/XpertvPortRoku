"""Oráculos de adjudicación, no pruebas del Bridge ni de Roku."""
import unittest
from binding_oracle import Oracle

class BindingTests(unittest.TestCase):
    def setUp(self): self.o=Oracle('E1','A',capacity=8)
    def issue(self,i='r1',seq=1,who='A',epoch='E1',payload='p'):
        return self.o.issue(epoch,who,i,seq,payload)
    def test_S01_cancel_before_accept(self):
        _,t=self.issue(); self.assertEqual(self.o.cancel('A',t),200); self.assertEqual(self.o.start('A',t,'p'),409); self.assertIsNone(self.o.active)
    def test_S02_accepted_lost_response(self):
        _,t=self.issue(); _,sid=self.o.start('A',t,'p'); self.o.publish(t,sid);self.o.disconnect();self.assertEqual(self.o.active,(t,sid));self.assertEqual(self.o.cancel('A',t),200);self.assertIsNone(self.o.active)
    def test_S03_late_response(self):
        _,t=self.issue(); _,s=self.o.start('A',t,'p');self.o.cancel('A',t);self.assertEqual(self.o.publish(t,s),409);self.assertIsNone(self.o.active)
    def test_S04_other_server(self):
        _,t=self.issue(); other=Oracle('E2','A');self.assertEqual(other.cancel('A',t),409)
    def test_S05_F04_delayed_start(self):
        _,a=self.issue();_,b=self.issue('r2',2);_,s=self.o.start('A',b,'p'); self.o.publish(b,s);self.assertEqual(self.o.start('A',a,'p'),409);self.assertEqual(self.o.active,(b,s));self.assertEqual(self.o.cancel('A',a),200);self.assertEqual(self.o.active,(b,s))
    def test_S06_cancel_duplicate(self):
        _,t=self.issue();_,s=self.o.start('A',t,'p');self.o.publish(t,s);self.assertEqual(self.o.cancel('A',t),200);self.assertEqual(self.o.cancel('A',t),200);self.assertEqual(self.o.retired,[s])
    def test_S07_wrong_sid(self):
        _,t=self.issue();_,s=self.o.start('A',t,'p');self.o.publish(t,s);self.assertEqual(self.o.cancel('A',t,'foreign'),409);self.assertEqual(self.o.active,(t,s))
    def test_S08_lease_and_acceptance(self):
        _,t=self.issue();_,s=self.o.start('A',t,'p'); self.o.publish(t,s);self.o.advance(61);self.assertEqual(self.o.active,(t,s));self.assertEqual(self.o.renew('A',t,s),200);self.o.advance(91);self.assertIsNone(self.o.active)
    def test_S09_F01_changed_order(self):
        _,t=self.issue();self.o.cancel('A',t);self.assertEqual(self.issue('r1',2)[0],409);self.assertEqual(self.o.start('A',t,'p'),409)
    def test_S10_conflicting_payload(self):
        _,t=self.issue();_,s=self.o.start('A',t,'p'); self.o.publish(t,s);self.assertEqual(self.issue(),(200,t));self.assertEqual(self.o.start('A',t,'p'),(200,s));self.assertEqual(self.o.start('A',t,'q'),409);self.assertEqual(self.o.active,(t,s))
    def test_S11_F03_expiry_restart(self):
        _,t=self.issue();self.o.cancel('A',t);self.o.advance(61);self.assertEqual(self.issue('r1',2)[0],409);self.assertEqual(self.o.start('A',t,'p'),409); new=Oracle('E2','A'); self.assertEqual(new.issue('E1','A','r1',2,'p')[0],409);self.assertEqual(new.start('A',t,'p'),409)
    def test_S12_F02_foreign_client(self):
        _,t=self.issue();_,s=self.o.start('A',t,'p'); self.o.publish(t,s);self.assertEqual(self.issue('r2',2,'B')[0],403);self.assertEqual(self.o.active,(t,s))
    def test_S13_authorized_transfer(self):
        _,a=self.issue();_,s=self.o.start('A',a,'p'); self.o.publish(a,s);self.assertEqual(self.o.transfer('B',False),403);self.assertEqual(self.o.transfer('B',True),200);_,b=self.issue('r2',1,'B');_,s2=self.o.start('B',b,'p');self.o.publish(b,s2);self.assertEqual(self.o.cancel('A',a),403);self.assertEqual(self.o.active,(b,s2));self.assertEqual(self.o.retired,[s])
    def test_S14_interleaving(self):
        _,a=self.issue();_,s=self.o.start('A',a,'p');_,b=self.issue('r2',2);_,s2=self.o.start('A',b,'p');self.assertEqual(self.o.publish(a,s),409);self.assertEqual(self.o.publish(b,s2),200);self.assertEqual(self.o.active,(b,s2))
    def test_S15_unauthorized_cancel(self):
        _,a=self.issue();_,s=self.o.start('A',a,'p'); self.o.publish(a,s);self.assertEqual(self.o.cancel('B',a),403);self.assertEqual(self.o.active,(a,s))
    def test_S16_independent_domains(self):
        _,a=self.issue();_,s=self.o.start('A',a,'p');self.o.publish(a,s); other=Oracle('E2','A');_,b=other.issue('E2','A','r1',1,'p');_,s2=other.start('A',b,'p');other.publish(b,s2);other.cancel('A',b);self.assertEqual(self.o.active,(a,s))
    def test_S17_delayed_intent_issue(self):
        _,b=self.issue('new',2);self.assertEqual(self.issue('old',1)[0],409);self.assertEqual(self.o.start('A',b,'p')[0],201)
    def test_S18_capacity(self):
        self.o.capacity=1;_,a=self.issue();self.o.cancel('A',a);self.o.advance(61);self.assertEqual(self.issue('r2',2)[0],503);self.assertEqual(self.issue('r1',2)[0],409)
    def test_S19_lost_http_not_cancel(self):
        _,a=self.issue();_,s=self.o.start('A',a,'p');self.o.publish(a,s);self.o.disconnect();self.assertEqual(self.o.active,(a,s));self.assertEqual(self.o.retired,[]);self.assertEqual(self.o.cancel('A',a),200);self.assertEqual(self.o.retired,[s])
    def test_S20_no_renewal_from_wrong_owner(self):
        _,a=self.issue();_,s=self.o.start('A',a,'p');self.o.publish(a,s);self.assertEqual(self.o.renew('B',a,s),403);self.o.advance(91);self.assertIsNone(self.o.active)
if __name__=='__main__': unittest.main(verbosity=2)

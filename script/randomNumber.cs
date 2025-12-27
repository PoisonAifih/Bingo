using System.Collections;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.UI;
using UnityEngine.SceneManagement;
using System.Linq;

public class randomNumber : MonoBehaviour
{
    public int num;
    public float timernow;
    public float timernew;
    public List<int> callednumber;
    public List<int> callednumber2;

    public GameObject buttonUI;
    public GameObject timerUI;
    public Slider timerslider;
    public Text timervalue;
    public GameObject settimer;

    public bool canmulai;

    private kertasbingo kb;
    private bolaGede bg;
    private PlayAudio auid;

    // Start is called before the first frame update
    void Start()
    {
        buttonUI.SetActive(true);
        timerUI.SetActive(false);
        timernow = timerslider.value;
        canmulai = false;
        settimer.SetActive(false);

        kb = FindObjectOfType<kertasbingo>();
        bg = FindObjectOfType<bolaGede>();
        auid = FindObjectOfType<PlayAudio>();

        if (!PlayerPrefs.HasKey("timer"))
        {
            PlayerPrefs.SetFloat("timer", 0);
            Load();
        }
        else
        {
            Load();
        }


    }

    private void Load()
    {
        timerslider.value = PlayerPrefs.GetFloat("timer");
        timernow = PlayerPrefs.GetFloat("timer");
    }

    private void Save()
    {
        PlayerPrefs.SetFloat("timer", timerslider.value);
    }




    private void Update()
    {
        timernew = timerslider.value;
        timervalue.text = timerslider.value.ToString();

        if(timernow == 0)
        {
            canmulai = false;
        }
        else if (timernow > 0)
        {
            canmulai = true;
        }
    }

    public void mulaigame()
    {
        if (canmulai == true)
        {
            StartCoroutine(gen_num());
            canmulai = false;
        }
        else if (canmulai == false)
        {
            settimer.SetActive(true);
        }

    }

    public void closesettimer()
    {
        settimer.SetActive(false);
    }

    public void buttontimer()
    {
        timerUI.SetActive(true);
    }

    public void oktimer()
    {
        timerUI.SetActive(false);
        timernow = timernew;
        Save();
    }

    public void closetimer()
    {
        timerUI.SetActive(false);
        timerslider.value = timernow;
    }

    public void stopgem()
    {
        StopAllCoroutines();
        canmulai = true;
    }

    public void restart()
    {
        SceneManager.LoadScene(0);
    }

    IEnumerator gen_num()
    {
        num = Random.Range(1, 76);
        while (callednumber.Contains(num)){
            num = Random.Range(1, 76);
        }
        Debug.Log("raw num" + num);

        /*
        if (num > 0 && num < 46)
        {
            if (!callednumber.Contains(num))
            {
                if (num >= 1 && num <= 15)
                {
                    Debug.Log("B " + num);
                }
                else if (num >= 16 && num <= 30)
                {
                    Debug.Log("I " + num);
                }
                else if (num >= 31 && num <= 45)
                {
                    Debug.Log("N " + num);
                }

                callednumber.Add(num);
                kb.spawnred(num);
                yield return new WaitForSeconds(timernow);
                StartCoroutine(gen_num());
            }
        }
        if (num > 45 && num < 76)
        {
            if (!callednumber2.Contains(num))
            {
                if (num >= 46 && num <= 60)
                {
                    Debug.Log("G " + num);
                }
                else if (num >= 61 && num <= 75)
                {
                    Debug.Log("O " + num);
                }

                callednumber2.Add(num);
                kb.spawnred(num);
                yield return new WaitForSeconds(timernow);
                StartCoroutine(gen_num());
            }
        }*/

        if (kb.countbutton < 75)
        {
            if (num >= 1 && num <= 15)
            {
                Debug.Log("B " + num);
            }
            else if (num >= 16 && num <= 30)
            {
                Debug.Log("I " + num);
            }
            else if (num >= 31 && num <= 45)
            {
                Debug.Log("N " + num);
            }
            else if (num >= 46 && num <= 60)
            {
                Debug.Log("G " + num);
            }
            else if (num >= 61 && num <= 75)
            {
                Debug.Log("O " + num);
            }
            Debug.Log(callednumber.Count);
            callednumber.Add(num);

            kb.spawnred(num);
            bg.bignum(num);
            auid.playIndoAU(num);

            yield return new WaitForSeconds(timernow);
            StartCoroutine(gen_num());
        }
        else if (kb.countbutton == 75)
        {
            StopAllCoroutines();
            canmulai = false;
        }
    }
}
